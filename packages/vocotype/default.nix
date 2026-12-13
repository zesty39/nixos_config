{
  vocotype,
  releaseDelayMs ? 500,
}:

vocotype.overrideAttrs (old: {
  # Keep the recorder running briefly after normal dictation. Reuse the
  # cancellable Fcitx timer so focus loss still stops recording immediately.
  postPatch = (old.postPatch or "") + ''
    substituteInPlace src/integrations/fcitx5/module/vocotype_module.cpp \
      --replace-fail 'fcitx::now(CLOCK_MONOTONIC) + PTT_AUTOREPEAT_RELEASE_GRACE_US' \
        'fcitx::now(CLOCK_MONOTONIC) +
          (is_recording_ && !recording_long_mode_ && !recording_edit_mode_
             ? ${toString releaseDelayMs}ULL * 1000
             : PTT_AUTOREPEAT_RELEASE_GRACE_US)'
  '';
})
