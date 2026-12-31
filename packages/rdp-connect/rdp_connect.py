import ctypes
import fcntl
import html
import ipaddress
import json
import os
import re
import resource
import select
import shlex
import subprocess
import sys
import tempfile
import threading
import time
import uuid
from collections.abc import Callable, Iterator, Sequence
from contextlib import closing, contextmanager, nullcontext, suppress
from importlib import import_module
from pathlib import Path
from typing import Any, Protocol


class InvalidField(ValueError):
    def __init__(self, field: str, message: str) -> None:
        super().__init__(message)
        self.field = field


# FreeRDP 3.33.1 session options. Keep endpoint, authentication, trust,
# indirect input, program loading and sensitive output under application control.
SESSION_OPTIONS = {
    "admin", "aero", "app", "app-cmd", "app-file", "app-guid", "app-icon", "app-name",
    "app-workdir", "async-channels", "async-update", "audio", "audio-mode", "auto-reconnect",
    "auto-reconnect-max-retries", "bitmap-cache", "bpp", "cache", "clipboard", "codec-cache",
    "compression", "compression-level", "decorations", "disp", "disable-output", "drive",
    "drives", "dynamic-resolution", "f", "floatbar", "fonts", "frame-ack", "gdi",
    "geometry", "gestures", "gfx", "gfx-h264", "gfx-progressive", "gfx-small-cache",
    "gfx-thin-client", "glyph-cache", "grab-keyboard", "grab-mouse", "h", "heartbeat",
    "home-drive", "jpeg", "jpeg-quality", "kbd", "kbd-fn-key", "kbd-lang", "kbd-remap",
    "kbd-subtype", "kbd-type", "kbd-unicode", "max-fast-path-size", "max-loop-time",
    "menu-anims", "microphone", "monitors", "mouse", "mouse-motion", "mouse-relative",
    "multimedia", "multimon", "multitouch", "multitransport", "network", "nsc",
    "offscreen-cache", "orientation", "parallel", "pheight", "printer", "pwidth",
    "prevent-session-lock", "rfx", "rfx-mode", "scale", "scale-desktop", "scale-device",
    "serial", "size", "smart-sizing", "sound", "span", "suppress-output", "t", "themes",
    "timeout", "timezone", "title", "toggle-fullscreen", "unmap-buttons", "usb", "video",
    "w", "wallpaper", "window-drag", "window-position", "wm-class", "workarea", "z",
}

CERTIFICATE_HEADER = re.compile(
    r"^(Certificate details for |!!!Certificate for )"
    r"([a-zA-Z0-9.:%\[\]_-]+:\d+) \(RDP-(?:Server|Gateway|Redirect)\)"
    r"(?::| has changed!!!)$"
)
FINGERPRINT = re.compile(r"\s+Thumbprint:\s+((?:[0-9a-f]{2}:){19,31}[0-9a-f]{2})", re.I)
CERTIFICATE_PROMPT = "Do you trust the above certificate? (Y/T/N) "
ERROR_CODE = re.compile(r"\b(?:ERRCONNECT|ERRINFO)_[A-Z0-9_]+\b")
AUTHENTICATION_ERRORS = {
    "AUTHENTICATION_FAILED", "INSUFFICIENT_PRIVILEGES", "PASSWORD_EXPIRED",
    "PASSWORD_CERTAINLY_EXPIRED", "CLIENT_REVOKED", "KDC_UNREACHABLE",
    "ACCOUNT_DISABLED", "PASSWORD_MUST_CHANGE", "LOGON_FAILURE", "WRONG_PASSWORD",
    "ACCESS_DENIED", "ACCOUNT_RESTRICTION", "ACCOUNT_LOCKED_OUT", "ACCOUNT_EXPIRED",
    "LOGON_TYPE_NOT_GRANTED", "NO_OR_MISSING_CREDENTIALS", "NTLM_BLOCKED",
}
PROTOCOL_ERRORS = {
    "TLS_CONNECT_FAILED", "SECURITY_NEGO_CONNECT_FAILED", "MCS_CONNECT_INITIAL_ERROR",
    "HYBRID_REQUIRED_BY_SERVER",
}
# RDP wire-protocol and licensing exchange errors from FreeRDP 3.33.1's freerdp/error.h.
SERVER_PROTOCOL_ERRORS = {
    "ERRINFO_LICENSE_BAD_CLIENT_MSG",
    "ERRINFO_LICENSE_CANT_FINISH_PROTOCOL",
    "ERRINFO_LICENSE_CLIENT_ENDED_PROTOCOL",
    "ERRINFO_LICENSE_BAD_CLIENT_ENCRYPTION",
    "ERRINFO_UNKNOWN_DATA_PDU_TYPE",
    "ERRINFO_UNKNOWN_PDU_TYPE",
    "ERRINFO_DATA_PDU_SEQUENCE",
    "ERRINFO_CONTROL_PDU_SEQUENCE",
    "ERRINFO_INVALID_CONTROL_PDU_ACTION",
    "ERRINFO_INVALID_INPUT_PDU_TYPE",
    "ERRINFO_INVALID_INPUT_PDU_MOUSE",
    "ERRINFO_INVALID_REFRESH_RECT_PDU",
    "ERRINFO_CONFIRM_ACTIVE_HAS_WRONG_SHAREID",
    "ERRINFO_CONFIRM_ACTIVE_HAS_WRONG_ORIGINATOR",
    "ERRINFO_PERSISTENT_KEY_PDU_BAD_LENGTH",
    "ERRINFO_PERSISTENT_KEY_PDU_ILLEGAL_FIRST",
    "ERRINFO_PERSISTENT_KEY_PDU_TOO_MANY_TOTAL_KEYS",
    "ERRINFO_PERSISTENT_KEY_PDU_TOO_MANY_CACHE_KEYS",
    "ERRINFO_INPUT_PDU_BAD_LENGTH",
    "ERRINFO_BITMAP_CACHE_ERROR_PDU_BAD_LENGTH",
    "ERRINFO_SECURITY_DATA_TOO_SHORT",
    "ERRINFO_VCHANNEL_DATA_TOO_SHORT",
    "ERRINFO_SHARE_DATA_TOO_SHORT",
    "ERRINFO_BAD_SUPPRESS_OUTPUT_PDU",
    "ERRINFO_CONFIRM_ACTIVE_PDU_TOO_SHORT",
    "ERRINFO_CAPABILITY_SET_TOO_SMALL",
    "ERRINFO_CAPABILITY_SET_TOO_LARGE",
    "ERRINFO_NO_CURSOR_CACHE",
    "ERRINFO_BAD_CAPABILITIES",
    "ERRINFO_VIRTUAL_CHANNEL_DECOMPRESSION",
    "ERRINFO_INVALID_VC_COMPRESSION_TYPE",
    "ERRINFO_INVALID_CHANNEL_ID",
    "ERRINFO_VCHANNELS_TOO_MANY",
    "ERRINFO_CACHE_CAP_NOT_SET",
    "ERRINFO_BITMAP_CACHE_ERROR_PDU_BAD_LENGTH2",
    "ERRINFO_OFFSCREEN_CACHE_ERROR_PDU_BAD_LENGTH",
    "ERRINFO_DRAWNINEGRID_CACHE_ERROR_PDU_BAD_LENGTH",
    "ERRINFO_GDIPLUS_PDU_BAD_LENGTH",
    "ERRINFO_BAD_MONITOR_DATA",
    "ERRINFO_VC_DECOMPRESSED_REASSEMBLE_FAILED",
    "ERRINFO_VC_DATA_TOO_LONG",
    "ERRINFO_BAD_FRAME_ACK_DATA",
    "ERRINFO_GRAPHICS_MODE_NOT_SUPPORTED",
    "ERRINFO_GRAPHICS_SUBSYSTEM_RESET_FAILED",
    "ERRINFO_GRAPHICS_SUBSYSTEM_FAILED",
    "ERRINFO_TIMEZONE_KEY_NAME_LENGTH_TOO_SHORT",
    "ERRINFO_TIMEZONE_KEY_NAME_LENGTH_TOO_LONG",
    "ERRINFO_DYNAMIC_DST_DISABLED_FIELD_MISSING",
    "ERRINFO_VC_DECODING_ERROR",
    "ERRINFO_VIRTUALDESKTOPTOOLARGE",
    "ERRINFO_MONITORGEOMETRYVALIDATIONFAILED",
    "ERRINFO_INVALIDMONITORCOUNT",
    "ERRINFO_UPDATE_SESSION_KEY_FAILED",
    "ERRINFO_DECRYPT_FAILED",
    "ERRINFO_ENCRYPT_FAILED",
    "ERRINFO_ENCRYPTION_PACKAGE_MISMATCH",
    "ERRINFO_DECRYPT_FAILED2",
    *(f"ERRINFO_SECURITY_DATA_TOO_SHORT{number}" for number in range(2, 24)),
}
NETWORK_ERRORS = {
    "DNS_ERROR", "DNS_NAME_NOT_FOUND", "CONNECT_FAILED", "CONNECT_TRANSPORT_FAILED",
    "ACTIVATION_TIMEOUT", "TARGET_BOOTING",
}
NORMAL_EXITS = {
    "ERRCONNECT_CONNECT_CANCELLED", "ERRINFO_RPC_INITIATED_DISCONNECT_BY_USER",
    "ERRINFO_LOGOFF_BY_USER",
}


class Wlfreerdp:
    def __init__(
        self,
        form: dict[str, str],
        *,
        confirm: Callable[[str, str, str | None], bool],
        notify: Callable[[str], None],
        executable: Sequence[str] = ("wlfreerdp",),
    ) -> None:
        self._arguments = self._build_arguments(form)
        self.target = self._arguments[0].removeprefix("/v:")
        self._confirm = confirm
        self._notify = notify
        self._executable = executable
        self._client: subprocess.Popen[bytes] | None = None

    def validate(self) -> None:
        # Use the same parser as wlfreerdp without constructing a client or loading credentials.
        library = ctypes.CDLL(os.environ.get("RDP_CONNECT_CLIENT_LIBRARY", "libfreerdp-client3.so.3"))
        library.freerdp_settings_new.argtypes = [ctypes.c_uint32]
        library.freerdp_settings_new.restype = ctypes.c_void_p
        library.freerdp_settings_free.argtypes = [ctypes.c_void_p]
        library.freerdp_settings_free.restype = None
        library.freerdp_client_settings_parse_command_line.argtypes = [
            ctypes.c_void_p, ctypes.c_int, ctypes.POINTER(ctypes.c_char_p), ctypes.c_int,
        ]
        library.freerdp_client_settings_parse_command_line.restype = ctypes.c_int
        settings = library.freerdp_settings_new(0)
        if not settings:
            raise OSError("FreeRDP settings allocation failed")
        options = [b"wlfreerdp", *(arg.encode() for arg in self._arguments)]
        strings = [ctypes.create_string_buffer(option) for option in options]
        pointers = [ctypes.cast(string, ctypes.c_char_p) for string in strings]
        argv = (ctypes.c_char_p * (len(options) + 1))(*pointers, None)
        try:
            if library.freerdp_client_settings_parse_command_line(settings, len(options), argv, 0):
                raise InvalidField("extra", "Additional arguments contain invalid names, out-of-range values, or conflicting options.")
        finally:
            library.freerdp_settings_free(settings)

    def start(self, password: str) -> None:
        assert self._client is None
        if re.search(r"[\x00\r\n]", password):
            raise InvalidField("password", "Passwords cannot contain line breaks.")
        # FreeRDP reads one option per line from this descriptor. Its standard input
        # remains separate for certificate confirmation.
        if any(not arg or re.search(r"[\x00\r\n]", arg) for arg in self._arguments):
            raise InvalidField("extra", "Connection arguments cannot contain line breaks.")
        descriptor = os.memfd_create("rdp-arguments", os.MFD_CLOEXEC)
        with os.fdopen(descriptor, "w+b") as stream:
            options = [*self._arguments, f"/p:{password}" if password else "/p"]
            stream.write(("\n".join(options) + "\n").encode())
            stream.seek(0)
            environment = {
                name: value for name, value in os.environ.items()
                if name != "FREERDP_ASKPASS" and not name.startswith("WLOG_")
            }
            environment["LC_ALL"] = "C"
            self._client = subprocess.Popen(
                [*self._executable, f"/args-from:fd:{descriptor}"],
                pass_fds=(descriptor,),
                stdin=subprocess.PIPE,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                env=environment,
            )

    def wait(self) -> None:
        client = self._client
        assert client is not None
        try:
            self._watch_output(client)
        except OSError:
            self._notify("certificate")

    @staticmethod
    def _build_arguments(form: dict[str, str]) -> list[str]:
        host = form.get("host", "").strip()
        if host.startswith("[") and host.endswith("]"):
            host = host[1:-1]
        if ":" in host:
            try:
                address = ipaddress.IPv6Address(host)
                if address.scope_id and not re.fullmatch(r"[a-zA-Z0-9_.-]+", address.scope_id):
                    raise ValueError
                host = f"[{address}]"
            except ValueError:
                raise InvalidField("host", "Enter a valid IPv6 address.") from None
        else:
            try:
                host = host.encode("idna").decode("ascii")
            except UnicodeError:
                raise InvalidField("host", "Enter a valid hostname or IP address.") from None
            if not re.fullmatch(r"[a-zA-Z0-9](?:[a-zA-Z0-9.-]*[a-zA-Z0-9.]|)", host):
                raise InvalidField("host", "Enter a valid hostname or IP address.")
        port = form.get("port", "")
        if not re.fullmatch(r"[0-9]{1,5}", port) or not 1 <= int(port) <= 65535:
            raise InvalidField("port", "Enter a port number from 1 to 65535.")
        username = form.get("username", "").strip()
        domain = form.get("domain", "").strip()
        if not username or re.search(r"[\x00-\x1f\x7f\\]", username):
            raise InvalidField("username", "Enter a username. Use the separate domain field for the domain.")
        if re.search(r"[\x00-\x1f\x7f\\]", domain):
            raise InvalidField("domain", "Enter a valid domain.")
        try:
            extra = shlex.split(form.get("extra", ""))
        except ValueError:
            raise InvalidField("extra", "Additional arguments contain invalid quotes or backslashes.") from None
        for argument in extra:
            match = re.fullmatch(r"[/+-]([a-z0-9-]+)(?::([^\x00-\x1f\x7f]+))?", argument)
            if not match or match[1] not in SESSION_OPTIONS:
                raise InvalidField("extra", "Additional arguments contain an unknown, unsupported, or conflicting option.")
            if match[1] == "size" and not re.fullmatch(
                r"[0-9]+x[0-9]+|[0-9]+%(?:wh?|hw?)?", match[2] or ""
            ):
                raise InvalidField("extra", "Additional arguments contain an invalid /size value.")
            if match[1] == "kbd" and re.search(r"(?:^|,)pipe:", match[2] or "", flags=re.I):
                raise InvalidField("extra", "Additional arguments cannot include a keyboard input pipe.")
        arguments = [f"/v:{host}:{int(port)}", f"/u:{username}"]
        if domain:
            arguments.append(f"/d:{domain}")
        return arguments + extra

    def _watch_output(self, client: subprocess.Popen[bytes]) -> None:
        assert client.stdout is not None and client.stdin is not None
        target = ""
        changed = False
        fingerprints: list[str] = []
        cancelled = False
        unmatched = False
        closed = False
        codes: set[str] = set()
        pending = b""
        with client:
            while chunk := os.read(client.stdout.fileno(), 4096):
                lines = (pending + chunk).split(b"\n")
                pending = lines.pop()
                for raw in lines:
                    line = raw.decode("utf-8", errors="replace").rstrip("\r")
                    codes.update(ERROR_CODE.findall(line))
                    closed = closed or line.endswith("Closed from Wayland")
                    if header := CERTIFICATE_HEADER.fullmatch(line):
                        target = header[2]
                        changed = header[1].startswith("!")
                        fingerprints.clear()
                    elif target and (fingerprint := FINGERPRINT.fullmatch(line)):
                        if len(fingerprints) < 3:
                            fingerprints.append(fingerprint[1])
                if pending == CERTIFICATE_PROMPT.encode():
                    answer = self._handle_certificate(target, fingerprints, changed)
                    if answer is None:
                        unmatched = True
                    else:
                        cancelled = not answer
                    try:
                        client.stdin.write(b"y\n" if answer else b"n\n")
                        client.stdin.flush()
                    except (BrokenPipeError, ValueError):
                        unmatched = True
                        break
                    target = ""
                    pending = b""
                if pending.rstrip() in {
                    b"Username:", b"Domain:", b"Password:", b"GatewayUsername:",
                    b"GatewayDomain:", b"GatewayPassword:", b"Smartcard-Pin:", b"FIDO2 PIN:",
                }:
                    client.stdin.close()
                    codes.add("ERRCONNECT_NO_OR_MISSING_CREDENTIALS")
                if len(pending) > 8192:
                    pending = b""
        if unmatched:
            self._notify("certificate")
        elif not cancelled:
            reason = self._classify_error(client.returncode, codes, closed)
            if reason:
                self._notify(reason)

    def _handle_certificate(
        self, target: str, fingerprints: list[str], changed: bool,
    ) -> bool | None:
        if not target or len(fingerprints) != (2 if changed else 1):
            return None
        return self._confirm(target, fingerprints[0], fingerprints[1] if changed else None)

    @staticmethod
    def _classify_error(return_code: int, codes: set[str], closed: bool) -> str | None:
        if closed or codes & NORMAL_EXITS:
            return None
        connection_errors = {code.removeprefix("ERRCONNECT_") for code in codes}
        if connection_errors & AUTHENTICATION_ERRORS or "ERRINFO_SERVER_FRESH_CREDENTIALS_REQUIRED" in codes:
            return "authentication"
        if connection_errors & PROTOCOL_ERRORS or codes & SERVER_PROTOCOL_ERRORS:
            return "protocol"
        if return_code == 42 or any(code.startswith("ERRINFO_") for code in codes):
            return "disconnected"
        if connection_errors & NETWORK_ERRORS:
            return "network"
        if return_code:
            return "client"
        return None


class ConfigError(Exception):
    pass


class KeyringError(Exception):
    pass


class KeyringCancelled(Exception):
    pass


class Secrets(Protocol):
    def read(self, connection_id: str) -> str | None: ...
    def write(self, connection_id: str, password: str) -> None: ...
    def delete(self, connection_id: str) -> None: ...


Record = dict[str, str]


IDENTITY_FIELDS = ("host", "port", "username", "domain")
RECORD_FIELDS = ("id", "name", *IDENTITY_FIELDS, "extra", "remembered")


class ConnectionStore:
    def __init__(self, directory: Path, secrets: Secrets) -> None:
        self.directory = directory
        self.config = directory / "connections.json"
        self.secrets = secrets

    @contextmanager
    def locked(self) -> Iterator[None]:
        try:
            self.directory.mkdir(mode=0o700, parents=True, exist_ok=True)
            lock = (self.directory / "connections.lock").open("a")
        except OSError as error:
            raise ConfigError from error
        with lock:
            try:
                fcntl.flock(lock, fcntl.LOCK_EX)
            except OSError as error:
                raise ConfigError from error
            yield

    def list(self) -> list[Record]:
        try:
            data = json.loads(self.config.read_text(encoding="utf-8"))
        except FileNotFoundError:
            return []
        except (OSError, ValueError) as error:
            raise ConfigError from error
        if not isinstance(data, list):
            raise ConfigError
        records: list[Record] = []
        for item in data:
            if not isinstance(item, dict) or not all(
                isinstance(item.get(field), str) for field in RECORD_FIELDS
            ):
                raise ConfigError
            if item["remembered"] not in ("", "yes"):
                raise ConfigError
            try:
                if uuid.UUID(item["id"]).hex != item["id"]:
                    raise ValueError
            except ValueError as error:
                raise ConfigError from error
            records.append(Record({field: item[field] for field in RECORD_FIELDS}))
        return records

    def replace(self, records: list[Record]) -> None:
        try:
            with tempfile.NamedTemporaryFile(
                mode="w", encoding="utf-8", dir=self.directory, delete=False
            ) as stream:
                new_file = Path(stream.name)
                try:
                    json.dump(records, stream, ensure_ascii=False, indent=2)
                    stream.write("\n")
                    stream.flush()
                    os.fsync(stream.fileno())
                    os.replace(new_file, self.config)
                finally:
                    new_file.unlink(missing_ok=True)
        except (OSError, ValueError) as error:
            raise ConfigError from error

    def connect(
        self,
        form: dict[str, str],
        password: str,
        *,
        save: bool,
        remember: bool,
        reuse: bool,
        start: Callable[[str], None],
    ) -> Callable[[], None] | None:
        if not save and not reuse:
            start(password)
            return None
        selected_id = form.get("id", "")
        reuse_saved = bool(not password and reuse and selected_id)
        name = form.get("name", "").strip()
        replacement = {
            field: form.get(field, "").strip() for field in (*IDENTITY_FIELDS, "extra")
        }
        supplied = password
        # Read the connection identity and secret in the same transaction as writers.
        with self.locked() if reuse_saved else nullcontext():
            records = self.list()
            record = self._find_record(records, selected_id)
            same_identity = record is not None and all(
                record[field] == replacement[field] for field in IDENTITY_FIELDS
            )
            if reuse_saved and not same_identity:
                raise InvalidField("password", "The saved connection changed. Enter the password again.")
            if selected_id and record is None:
                raise ConfigError
            if save:
                self.validate_name(records, record, name)
            if reuse_saved and record is not None:
                password = self.secrets.read(selected_id) or "" if record["remembered"] == "yes" else ""
                if not password:
                    raise InvalidField("password", "The saved password is missing from the keyring. Enter it again.")
        start(password)
        if not save:
            return None

        def persist() -> None:
            with self.locked():
                current = self.list()
                selected = self._find_record(current, selected_id)
                if selected != record:
                    raise ConfigError
                self.validate_name(current, selected, name)
                connection_id = record["id"] if record else uuid.uuid4().hex
                had_secret = record is not None and record["remembered"] == "yes"
                update_secret = bool(remember and supplied)
                remove_secret = had_secret and not same_identity and not update_secret
                replacement.update(
                    id=connection_id, name=name,
                    remembered="yes" if update_secret or (had_secret and same_identity) else "",
                )
                updated = [replacement if row is selected else row for row in current]
                if selected is None:
                    updated.append(replacement)
                self.update_records(
                    updated, connection_id, supplied if update_secret else None,
                    change_secret=update_secret or remove_secret, had_secret=had_secret,
                )

        return persist

    @staticmethod
    def _find_record(records: list[Record], connection_id: str) -> Record | None:
        return next((row for row in records if row["id"] == connection_id), None)

    @staticmethod
    def validate_name(records: list[Record], selected: Record | None, name: str) -> None:
        if not name:
            raise InvalidField("name", "Enter a name to save this connection.")
        if any(row is not selected and row["name"].casefold() == name.casefold() for row in records):
            raise InvalidField("name", "A connection with this name already exists.")

    def delete(self, connection_id: str) -> None:
        with self.locked():
            records = self.list()
            record = self._find_record(records, connection_id)
            if record is None:
                raise ConfigError
            had_secret = record["remembered"] == "yes"
            self.update_records(
                [row for row in records if row is not record], connection_id,
                None, change_secret=had_secret, had_secret=had_secret,
            )

    def update_records(
        self,
        records: list[Record],
        connection_id: str,
        password: str | None,
        *,
        change_secret: bool,
        had_secret: bool,
    ) -> None:
        previous = None
        if change_secret:
            if had_secret:
                previous = self.secrets.read(connection_id)
            if password is None:
                self.secrets.delete(connection_id)
            else:
                self.secrets.write(connection_id, password)
        try:
            self.replace(records)
        except ConfigError:
            if change_secret:
                if previous is None:
                    self.secrets.delete(connection_id)
                else:
                    self.secrets.write(connection_id, previous)
            raise


FORM_LIMIT = 65536
MESSAGES = {
    "authentication": "Sign-in failed. Check your username, domain, password, and account permissions.",
    "certificate": "Could not process the server certificate. Verify it with your administrator and try again.",
    "client": "Could not run the remote desktop client. Check your Wayland session and additional arguments.",
    "config": "Could not read or update saved connections. Check directory permissions and available disk space.",
    "disconnected": "The remote desktop disconnected unexpectedly. Check the network and server before reconnecting.",
    "keyring": "Could not access the system keyring. Unlock your login keyring and try again.",
    "network": "Could not reach the remote host. Check the host, port, network, and server status.",
    "protocol": "The remote desktop protocol failed. Verify the server settings and certificate with your administrator.",
}


class SecretConnection:
    # SecretStorage's item and collection creation can wait for prompts without a timeout.
    # Bound both D-Bus calls and prompt signals for each operation via Jeepney's public API.
    def __init__(self, bus: Any) -> None:
        self.bus = bus
        self.deadline = time.monotonic() + 35

    def __getattr__(self, name: str) -> Any:
        return getattr(self.bus, name)

    def remaining(self, timeout: float | None) -> float:
        remaining = self.deadline - time.monotonic()
        if remaining <= 0:
            raise TimeoutError
        return min(remaining, timeout) if timeout is not None else remaining

    def send_and_get_reply(self, message: Any, *, timeout: float | None = None) -> Any:
        return self.bus.send_and_get_reply(message, timeout=self.remaining(timeout))

    def recv_until_filtered(self, queue: Any, *, timeout: float | None = None) -> Any:
        return self.bus.recv_until_filtered(queue, timeout=self.remaining(timeout))


class SecretService:
    @contextmanager
    def collection(self) -> Iterator[Any]:
        storage = import_module("secretstorage")
        try:
            with closing(storage.dbus_init()) as bus:
                collection = storage.get_default_collection(SecretConnection(bus))
                if collection.is_locked() and collection.unlock():
                    raise KeyringCancelled
                yield collection
        except KeyringCancelled:
            raise
        except storage.PromptDismissedException as error:
            raise KeyringCancelled from error
        except Exception as error:
            raise KeyringError from error

    @staticmethod
    def attributes(connection_id: str) -> dict[str, str]:
        return {"application": "noctalia-rdp-connect", "connection": connection_id}

    def read(self, connection_id: str) -> str | None:
        with self.collection() as collection:
            item = next(collection.search_items(self.attributes(connection_id)), None)
            return item.get_secret().decode("utf-8") if item else None

    def write(self, connection_id: str, password: str) -> None:
        with self.collection() as collection:
            collection.create_item(
                "Remote Desktop Connection", self.attributes(connection_id), password.encode(), replace=True,
            )

    def delete(self, connection_id: str) -> None:
        with self.collection() as collection:
            for item in collection.search_items(self.attributes(connection_id)):
                item.delete()


def notify(target: str, reason: str) -> None:
    try:
        subprocess.run(
            ["notify-send", "--app-name=Remote Desktop Connection", "--icon=preferences-desktop-remote-desktop",
             "--", "Remote Desktop Connection", f"{html.escape(target)}\n{MESSAGES[reason]}"],
            stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
            timeout=10,
        )
    except (OSError, subprocess.TimeoutExpired):
        pass


def confirm_certificate(target: str, fingerprint: str, previous: str | None) -> bool:
    if previous is None:
        message = f"{target}\n\nThe server certificate is not trusted.\n\nCertificate fingerprint\n{fingerprint}"
        accept = "Trust and Connect"
    else:
        message = (
            f"{target}\n\nThe server certificate has changed.\n\nPrevious fingerprint\n{previous}\n\nNew fingerprint\n{fingerprint}"
        )
        accept = "Replace and Connect"
    message += "\n\nVerify the fingerprint through a trusted channel before continuing."
    result = subprocess.run(
        ["zenity", "--question", "--title=Remote Desktop Certificate", "--default-cancel",
         "--no-markup", f"--text={message}", f"--ok-label={accept}", "--cancel-label=Cancel"],
        stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    if result.returncode not in (0, 1):
        raise OSError("Certificate dialog failed")
    return result.returncode == 0


Reporter = Callable[[dict[str, Any]], None]
Foreground = Callable[[], bool]


def background(job: Callable[[Reporter, Foreground], None]) -> None:
    # Under Noctalia the foreground command returns as soon as its result is ready.
    read_pipe, write_pipe = os.pipe()
    if os.fork():
        os.close(write_pipe)
        with os.fdopen(read_pipe, encoding="utf-8") as stream:
            sys.stdout.write(stream.read())
        return

    os.close(read_pipe)
    with os.fdopen(write_pipe, "w", encoding="utf-8") as reply:
        poller = select.poll()
        poller.register(write_pipe, select.POLLERR | select.POLLHUP)
        deadline = time.monotonic() + 50

        def waiting() -> bool:
            return time.monotonic() < deadline and not poller.poll(0)

        def report(result: dict[str, Any]) -> None:
            if not reply.closed:
                with suppress(BrokenPipeError):
                    json.dump(result, reply, ensure_ascii=False)
                    reply.close()

        try:
            os.setsid()
            with open(os.devnull, "r+b", buffering=0) as null:
                for descriptor in (0, 1, 2):
                    os.dup2(null.fileno(), descriptor)
            job(report, waiting)
        except (OSError, ValueError):
            try:
                report({"ok": False, "reason": "client"})
            except OSError:
                pass
        finally:
            os._exit(0)


def prepare(report: Reporter) -> None:
    # Noctalia has direct argv and a file writer but no child-stdin API.
    # This exposes an owner-only anonymous descriptor via procfs until consumed.
    descriptor = os.memfd_create("rdp-request", os.MFD_CLOEXEC)
    try:
        os.fchmod(descriptor, 0o600)
        report({"ok": True, "path": f"/proc/{os.getpid()}/fd/{descriptor}"})
        for _ in range(200):
            if os.fstat(descriptor).st_mode & 0o777 == 0:
                break
            time.sleep(0.1)
    finally:
        os.close(descriptor)


def consume_request(path: str) -> dict[str, Any]:
    if not re.fullmatch(r"/proc/[1-9]\d*/fd/\d+", path):
        raise ValueError
    if os.readlink(path) != "/memfd:rdp-request (deleted)":
        raise ValueError
    with open(path, "r+b") as stream:
        info = os.fstat(stream.fileno())
        if info.st_uid != os.getuid() or info.st_mode & 0o777 != 0o600:
            raise ValueError
        form = stream.read(FORM_LIMIT + 1)
        stream.truncate(0)
        os.fchmod(stream.fileno(), 0)
    if len(form) > FORM_LIMIT:
        raise InvalidField("extra", "The form data is too long.")
    request = json.loads(form)
    if not isinstance(request, dict):
        raise ValueError
    return request


def store_for(data_dir: str) -> ConnectionStore:
    path = Path(data_dir)
    if not path.is_absolute():
        raise ConfigError
    return ConnectionStore(path, SecretService())


def connect(path: str, data_dir: str, report: Reporter, waiting: Foreground) -> None:
    target = "Remote Desktop"
    reported: set[str] = set()
    notice_lock = threading.Lock()

    def failure(reason: str) -> None:
        with notice_lock:
            if reason in reported:
                return
            reported.add(reason)
        notify(target, reason)

    try:
        request = consume_request(path)
    except InvalidField as error:
        report({"ok": False, "field": error.field, "message": str(error)})
        return
    except (OSError, ValueError):
        report({"ok": False, "reason": "request"})
        return

    try:
        form = request["form"]
        password = request["password"]
        if not isinstance(form, dict) or not all(isinstance(value, str) for value in form.values()):
            raise ValueError
        if not isinstance(password, str):
            raise ValueError
        client = Wlfreerdp(form, confirm=confirm_certificate, notify=failure)
        target = client.target
        client.validate()

        def start(secret: str) -> None:
            if not waiting():
                raise KeyringCancelled
            client.start(secret)

        persist = store_for(data_dir).connect(
            form, password, save=request.get("save") is True,
            remember=request.get("remember") is True, reuse=request.get("reuse") is True,
            start=start,
        )
    except KeyringCancelled:
        report({"ok": False})
        return
    except InvalidField as error:
        report({"ok": False, "field": error.field, "message": str(error)})
        return
    except (ConfigError, KeyringError, OSError, KeyError, ValueError) as error:
        reason = "config" if isinstance(error, ConfigError) else (
            "keyring" if isinstance(error, KeyringError) else "client"
        )
        report({"ok": False})
        failure(reason)
        return

    def save_connection(save: Callable[[], None]) -> None:
        try:
            save()
        except KeyringCancelled:
            pass
        except KeyringError:
            failure("keyring")
        except (ConfigError, InvalidField):
            failure("config")

    report({"ok": True})
    saving = threading.Thread(target=save_connection, args=(persist,)) if persist else None
    if saving:
        saving.start()
    try:
        client.wait()
    finally:
        if saving:
            saving.join()


def main(arguments: list[str]) -> int:
    os.umask(0o077)
    for name in tuple(os.environ):
        if name.startswith("WLOG_"):
            del os.environ[name]
    resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
    match arguments:
        case ["prepare"]:
            background(lambda report, _: prepare(report))
        case ["connect", path, data_dir]:
            background(lambda report, waiting: connect(path, data_dir, report, waiting))
        case ["list", data_dir]:
            try:
                result = {"ok": True, "records": store_for(data_dir).list()}
            except ConfigError:
                result = {"ok": False}
                notify("Saved Connections", "config")
            print(json.dumps(result, ensure_ascii=False))
        case ["delete", data_dir, connection_id, target]:
            try:
                store_for(data_dir).delete(connection_id)
                result = {"ok": True}
            except KeyringCancelled:
                result = {"ok": False}
            except (ConfigError, KeyringError) as error:
                result = {"ok": False}
                notify(target, "keyring" if isinstance(error, KeyringError) else "config")
            print(json.dumps(result, ensure_ascii=False))
        case _:
            return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
