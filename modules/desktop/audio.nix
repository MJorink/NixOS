{
  flake.modules.nixos.audio = {
    security.rtkit.enable = true;
    services.pulseaudio.enable = false;
    services.pipewire = {
      enable = true;
      alsa.enable = false;
      pulse.enable = true;
      wireplumber.enable = true;
    };
  };
}
