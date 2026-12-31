import sys
import unittest
from collections.abc import Callable

from rdp_connect import (
    ConnectionStore, InvalidField, KeyringCancelled, KeyringError, SecretService,
    Wlfreerdp, connect,
)


FORM = {"host": "remote.example", "port": "3389", "username": "person"}


def run_client(
    form: dict[str, str],
    code: str,
    *arguments: str,
    password: str = "",
    confirm: Callable[[str, str, str | None], bool] = lambda *_: False,
) -> list[str]:
    notices: list[str] = []
    client = Wlfreerdp(
        form, confirm=confirm, notify=notices.append,
        executable=[sys.executable, "-c", code, *arguments],
    )
    client.validate()
    client.start(password)
    client.wait()
    return notices


class ConnectionTest(unittest.TestCase):
    def test_makes_an_argument_vector_preserving_quoted_spaces(self):
        form = FORM | {
            "domain": "EXAMPLE",
            "extra": '/size:1280x720 /t:"Desk with spaces" +clipboard',
        }
        client_code = r'''
import os
import sys

descriptor = int(sys.argv[1].removeprefix("/args-from:fd:"))
with os.fdopen(descriptor) as stream:
    assert stream.read().splitlines() == [
        "/v:remote.example:3389", "/u:person", "/d:EXAMPLE",
        "/size:1280x720", "/t:Desk with spaces", "+clipboard", "/p",
    ]
'''
        notices = run_client(form, client_code)
        self.assertEqual(notices, [])

    def test_blocks_settings_that_can_override_connection_or_trust(self):
        for option in (
            "/cert:ignore", "/p:secret", "/args-from:stdin", "work.rdp",
            "/v:elsewhere", "/from-stdin", "/gateway:p:secret", "-authentication",
            "/proxy:http://someone:secret@proxy", "/password-is-pin",
        ):
            with self.subTest(option=option), self.assertRaisesRegex(ValueError, "Additional arguments"):
                Wlfreerdp(
                    FORM | {"extra": option}, confirm=lambda *_: False, notify=lambda _: None,
                ).validate()

    def test_passes_password_without_process_arguments_or_environment(self):
        client_code = r"""
import os
import sys

password = 'spaces $ (' + ' and "quotes"'
assert password.encode() not in open('/proc/self/cmdline', 'rb').read()
assert password.encode() not in open('/proc/self/environ', 'rb').read()
descriptor = int(sys.argv[1].removeprefix('/args-from:fd:'))
assert os.fstat(0) != os.fstat(descriptor)
with os.fdopen(descriptor) as stream:
    assert stream.read() == '/v:remote.example:3389\n/u:person\n/p:' + password + '\n'
"""
        notices = run_client(FORM, client_code, password='spaces $ ( and "quotes"')
        self.assertEqual(notices, [])

    def test_validates_extra_values_and_rejects_multiline_ipv6_scopes(self):
        with self.assertRaisesRegex(ValueError, "Additional arguments"):
            Wlfreerdp(
                FORM | {"extra": "/size:invalid"}, confirm=lambda *_: False, notify=lambda _: None,
            ).validate()
        with self.assertRaisesRegex(ValueError, "IPv6"):
            Wlfreerdp(
                FORM | {"host": "::1%scope\n-p:secret"}, confirm=lambda *_: False, notify=lambda _: None,
            ).validate()

    def test_client_validates_presentation_values_and_conflicts_before_launch(self):
        for options in (
            "/size:99999x720", "/smart-sizing:invalid",
            "+dynamic-resolution /smart-sizing",
        ):
            with self.subTest(options=options), self.assertRaises(InvalidField) as error:
                Wlfreerdp(
                    FORM | {"extra": options}, confirm=lambda *_: False, notify=lambda _: None,
                ).validate()
            self.assertEqual(error.exception.field, "extra")
        from pathlib import Path
        from tempfile import TemporaryDirectory

        with TemporaryDirectory() as directory:
            shared = Path(directory) / "folder with spaces"
            shared.mkdir()
            options = (
                f'/drive:Share,"{shared}" +drives +home-drive /microphone /printer '
                "/usb:id:1234:5678 /monitors:0 /timeout:5000"
            )
            client_code = '''
import os
import sys

descriptor = int(sys.argv[2].removeprefix("/args-from:fd:"))
with os.fdopen(descriptor) as stream:
    assert sys.argv[1] in stream.read().splitlines()
'''
            notices = run_client(FORM | {"extra": options}, client_code, f"/drive:Share,{shared}")
            self.assertEqual(notices, [])


class CertificateTest(unittest.TestCase):
    def test_prompts_for_first_and_changed_certificates_and_defaults_to_rejection(self):
        new = ":".join(["ad"] * 32)
        old = ":".join(["be"] * 32)
        client_code = """
import sys
new, old = sys.argv[1:3]
prompt = "Do you trust the above certificate? (Y/T/N) "
print(f"Certificate details for remote.example:3389 (RDP-Server):\\n"
      f"\\tThumbprint:  {new}\\n{prompt}", end="", flush=True)
assert input() == "y"
print(f"!!!Certificate for remote.example:3389 (RDP-Server) has changed!!!\\n"
      f"New Certificate details:\\n\\tThumbprint:  {new}\\n"
      f"Old Certificate details:\\n\\tThumbprint:  {old}\\n{prompt}", end="", flush=True)
assert input() == "n"
print("ERRCONNECT_TLS_CONNECT_FAILED [0x00020008]")
sys.exit(255)
"""
        requests = []

        def confirm(target, new_fingerprint, old_fingerprint):
            requests.append((target, new_fingerprint, old_fingerprint))
            return old_fingerprint is None

        notices = run_client(FORM, client_code, new, old, confirm=confirm)
        self.assertEqual(requests, [
            ("remote.example:3389", new, None),
            ("remote.example:3389", new, old),
        ])
        self.assertEqual(notices, [])

    def test_reports_certificate_failure_when_the_dialog_cannot_open(self):
        client_code = """
print("Certificate details for remote.example:3389 (RDP-Server):")
print("\tThumbprint:  " + ":".join(["ad"] * 32))
print("Do you trust the above certificate? (Y/T/N) ", end="", flush=True)
raise SystemExit(255)
"""

        def confirm(*_):
            raise FileNotFoundError("zenity")

        notices = run_client(FORM, client_code, confirm=confirm)
        self.assertEqual(notices, ["certificate"])


class FailureTest(unittest.TestCase):
    def test_reports_one_classified_failure_without_returning_client_diagnostics(self):
        for output, status, expected in (
            ("ERRCONNECT_AUTHENTICATION_FAILED\nERRCONNECT_AUTHENTICATION_FAILED\n/p:secret", 255, ["authentication"]),
            ("ERRCONNECT_DNS_NAME_NOT_FOUND", 255, ["network"]),
            ("ERRCONNECT_TLS_CONNECT_FAILED", 255, ["protocol"]),
            ("ERRINFO_ENCRYPTION_PACKAGE_MISMATCH", 0, ["protocol"]),
            ("ERRINFO_SECURITY_DATA_TOO_SHORT12", 0, ["protocol"]),
            ("ERRINFO_DECRYPT_FAILED2", 42, ["protocol"]),
            ("ERRINFO_BITMAP_CACHE_ERROR_PDU_BAD_LENGTH2", 0, ["protocol"]),
            ("ERRINFO_INVALID_CHANNEL_ID", 42, ["protocol"]),
            ("ERRINFO_MONITORGEOMETRYVALIDATIONFAILED", 0, ["protocol"]),
            ("ERRINFO_LICENSE_BAD_CLIENT_ENCRYPTION", 0, ["protocol"]),
            ("ERRINFO_LICENSE_CANT_FINISH_PROTOCOL", 0, ["protocol"]),
            ("ERRINFO_LICENSE_NO_LICENSE_SERVER", 0, ["disconnected"]),
            ("ERRINFO_PEER_DISCONNECTED", 0, ["disconnected"]),
            ("ERRCONNECT_CONNECT_TRANSPORT_FAILED", 42, ["disconnected"]),
            ("ERRCONNECT_CONNECT_CANCELLED", 255, []),
            ("Closed from Wayland", 0, []),
            ("ERRINFO_RPC_INITIATED_LOGOFF", 0, ["disconnected"]),
            ("ERRINFO_RPC_INITIATED_DISCONNECT", 0, ["disconnected"]),
            ("ERRINFO_LOGOFF_BY_USER", 0, []),
            ("ERRINFO_RPC_INITIATED_DISCONNECT_BY_USER", 0, []),
            ("ERRINFO_SERVER_FRESH_CREDENTIALS_REQUIRED", 0, ["authentication"]),
        ):
            with self.subTest(output=output, status=status):
                client_code = "import sys; print(sys.argv[1]); sys.exit(int(sys.argv[2]))"
                notices = run_client(FORM, client_code, output, str(status))
                self.assertEqual(notices, expected)


class LaunchTest(unittest.TestCase):
    def test_stale_request_returns_an_error_for_the_panel_to_notify(self):
        import os
        from tempfile import TemporaryDirectory
        from unittest.mock import patch

        descriptor = os.memfd_create("rdp-request", os.MFD_CLOEXEC)
        with os.fdopen(descriptor, "wb") as stream, TemporaryDirectory() as directory:
            os.fchmod(stream.fileno(), 0)
            path = f"/proc/{os.getpid()}/fd/{descriptor}"
            replies = []
            with patch("rdp_connect.subprocess.run") as run:
                connect(path, directory, replies.append, lambda: True)
                run.assert_not_called()
        self.assertEqual(replies, [{"ok": False, "reason": "request"}])

    def test_unlocking_to_save_cannot_delay_the_launch_reply_or_certificate(self):
        import json
        import os
        import threading
        import time
        from pathlib import Path
        from tempfile import TemporaryDirectory
        from types import SimpleNamespace
        from unittest.mock import Mock, patch

        with TemporaryDirectory() as directory:
            root = Path(directory)
            certificate = root / "certificate"
            client = root / "wlfreerdp"
            client.write_text(
                f"#!{sys.executable}\n"
                "print('Certificate details for remote.example:3389 (RDP-Server):')\n"
                "print('\\tThumbprint:  ' + ':'.join(['ad'] * 32))\n"
                "print('Do you trust the above certificate? (Y/T/N) ', end='', flush=True)\n"
                "assert input() == 'n'\n"
            )
            dialog = root / "zenity"
            dialog.write_text(
                f"#!{sys.executable}\n"
                "from pathlib import Path\n"
                f"Path({str(certificate)!r}).touch()\n"
                "raise SystemExit(1)\n"
            )
            client.chmod(0o700)
            dialog.chmod(0o700)

            started = threading.Event()
            finish = threading.Event()
            collection = Mock()
            collection.is_locked.return_value = True

            def unlock():
                started.set()
                if not finish.wait(timeout=5):
                    raise TimeoutError
                return False

            collection.unlock.side_effect = unlock
            storage = SimpleNamespace(
                dbus_init=Mock(), get_default_collection=Mock(return_value=collection),
                PromptDismissedException=type("PromptDismissed", (Exception,), {}),
            )
            request = {
                "form": {"name": "Desk", "host": "remote.example", "port": "3389", "username": "user"},
                "password": "synthetic password", "save": True, "remember": True,
            }
            descriptor = os.memfd_create("rdp-request", os.MFD_CLOEXEC)
            with os.fdopen(descriptor, "wb") as stream:
                stream.write(json.dumps(request).encode())
                stream.flush()
                os.fchmod(descriptor, 0o600)
                path = f"/proc/{os.getpid()}/fd/{descriptor}"
                replies = []
                worker = threading.Thread(
                    target=connect, args=(path, directory, replies.append, lambda: True)
                )
                with patch.dict(os.environ, PATH=f"{directory}:{os.environ['PATH']}"):
                    with patch("rdp_connect.import_module", return_value=storage):
                        worker.start()
                        try:
                            self.assertTrue(started.wait(timeout=3))
                            self.assertEqual(replies, [{"ok": True}])
                            for _ in range(30):
                                if certificate.exists():
                                    break
                                time.sleep(0.05)
                            self.assertTrue(certificate.exists())
                        finally:
                            finish.set()
                            worker.join(timeout=6)
                self.assertFalse(worker.is_alive())
                self.assertTrue((root / "connections.json").exists())


class KeyringTest(unittest.TestCase):
    def test_treats_dismissal_as_cancellation_and_timeout_as_failure(self):
        from types import SimpleNamespace
        from unittest.mock import Mock, patch

        class PromptDismissed(Exception):
            pass

        collection = Mock()
        collection.is_locked.return_value = True
        collection.unlock.return_value = True
        storage = SimpleNamespace(
            dbus_init=Mock(), get_default_collection=Mock(return_value=collection),
            PromptDismissedException=PromptDismissed,
        )
        with patch("rdp_connect.import_module", return_value=storage):
            with self.assertRaises(KeyringCancelled):
                SecretService().read("example")
            collection.unlock.side_effect = TimeoutError
            with self.assertRaises(KeyringError):
                SecretService().read("example")
            collection.is_locked.return_value = False
            collection.create_item.side_effect = PromptDismissed
            with self.assertRaises(KeyringCancelled):
                SecretService().write("example", "test secret")


class StoreTest(unittest.TestCase):
    def test_connect_does_not_save_by_default_and_only_saves_after_launch(self):
        from pathlib import Path
        from tempfile import TemporaryDirectory

        with TemporaryDirectory() as directory:
            store = ConnectionStore(Path(directory), MemorySecrets())
            form = {"name": "Desk", "host": "remote.example", "port": "3389", "username": "person"}
            launches = []

            def fail(*_):
                raise FileNotFoundError()

            persist = store.connect(
                form, "", save=False, remember=False, reuse=False, start=launches.append,
            )
            self.assertIsNone(persist)
            self.assertEqual(store.list(), [])
            with self.assertRaises(FileNotFoundError):
                store.connect(form, "", save=True, remember=False, reuse=False, start=fail)
            self.assertEqual(store.list(), [])
            persist = store.connect(
                form, "", save=True, remember=False, reuse=False, start=launches.append,
            )
            self.assertEqual(store.list(), [])
            assert persist is not None
            persist()
            self.assertEqual([record["name"] for record in store.list()], ["Desk"])
            self.assertEqual(len(launches), 2)

    def test_missing_remembered_password_does_not_start_a_connection(self):
        from pathlib import Path
        from tempfile import TemporaryDirectory

        with TemporaryDirectory() as directory:
            secrets = MemorySecrets()
            store = ConnectionStore(Path(directory), secrets)
            form = {"name": "Desk", "host": "remote.example", "port": "3389", "username": "person"}
            self.save(store, form, "test password", remember=True)
            record, = store.list()
            secrets.values.clear()
            launches = []
            with self.assertRaises(InvalidField) as error:
                store.connect(record, "", save=False, remember=False, reuse=True, start=launches.append)
            self.assertEqual((error.exception.field, launches), ("password", []))

    def test_reuse_cannot_read_a_new_password_for_an_old_endpoint(self):
        import fcntl
        from concurrent.futures import ThreadPoolExecutor
        from pathlib import Path
        from tempfile import TemporaryDirectory
        from threading import Event

        secret_replaced = Event()
        finish_write = Event()

        class PausedSecrets(MemorySecrets):
            def write(self, connection_id, password):
                super().write(connection_id, password)
                if password == "new password":
                    secret_replaced.set()
                    if not finish_write.wait(timeout=5):
                        raise TimeoutError

        with TemporaryDirectory() as directory, ThreadPoolExecutor(max_workers=2) as pool:
            secrets = PausedSecrets()
            writer = ConnectionStore(Path(directory), secrets)
            reader = ConnectionStore(Path(directory), secrets)
            self.save(writer, FORM | {"name": "Desk"}, "old password", remember=True)
            old_record, = reader.list()
            persist = writer.connect(
                old_record | {"host": "new.example"}, "new password",
                save=True, remember=True, reuse=False, start=lambda _: None,
            )
            assert persist is not None
            saving = pool.submit(persist)
            launches = []
            try:
                self.assertTrue(secret_replaced.wait(timeout=2))
                connecting = pool.submit(
                    reader.connect, old_record, "",
                    save=False, remember=False, reuse=True, start=launches.append,
                )
                with self.assertRaises(TimeoutError):
                    connecting.result(timeout=0.2)
            finally:
                finish_write.set()
            saving.result(timeout=2)
            with self.assertRaisesRegex(InvalidField, "Enter.*password") as error:
                connecting.result(timeout=2)
            self.assertEqual(error.exception.field, "password")
            self.assertEqual(launches, [])
            new_record, = reader.list()

            def start(password):
                with (Path(directory) / "connections.lock").open("a") as lock:
                    fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                    launches.append(password)

            reader.connect(new_record, "", save=False, remember=False, reuse=True, start=start)
            self.assertEqual(launches, ["new password"])

    def test_renames_reuses_and_deletes_a_remembered_connection(self):
        from pathlib import Path
        from tempfile import TemporaryDirectory

        with TemporaryDirectory() as directory:
            secrets = MemorySecrets()
            store = ConnectionStore(Path(directory), secrets)
            form = {"name": "Desk", "host": "remote.example", "port": "3389", "username": "person"}
            launches = []

            self.save(store, form, "original secret", remember=True, start=launches.append)
            record, = store.list()
            changed = record | {"name": "New desk"}
            self.save(store, changed, "", reuse=True, start=launches.append)
            renamed, = store.list()
            self.assertEqual(renamed["id"], record["id"])
            self.assertEqual(renamed["name"], "New desk")
            self.save(store, renamed | {"port": "3390"}, "", reuse=False, start=launches.append)
            self.assertEqual(launches, ["original secret", "original secret", ""])
            self.assertEqual(secrets.values, {})
            self.save(store, renamed, "another secret", remember=True, start=launches.append)
            store.delete(renamed["id"])
            self.assertEqual(store.list(), [])
            self.assertEqual(secrets.values, {})
            self.assertNotIn("secret", store.config.read_text())


    @staticmethod
    def save(store, form, password, *, remember=False, reuse=False, start=lambda _: None):
        persist = store.connect(
            form, password, save=True, remember=remember, reuse=reuse, start=start,
        )
        assert persist is not None
        persist()


class MemorySecrets:
    def __init__(self):
        self.values = {}

    def read(self, connection_id):
        return self.values.get(connection_id)

    def write(self, connection_id, password):
        self.values[connection_id] = password

    def delete(self, connection_id):
        self.values.pop(connection_id, None)


if __name__ == "__main__":
    unittest.main()
