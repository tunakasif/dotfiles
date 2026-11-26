let
  upstream = "127.0.0.1:19191";
in {
  virtualisation.oci-containers = {
    backend = "docker";
    containers.dispatcharr = {
      # Dispatcharr 0.34.1, pinned independently of the moving release tag.
      image = "ghcr.io/dispatcharr/dispatcharr@sha256:3716ebb0aba133fe8b3d311505dc49966b7fddff742d9ab710ccd19d04658195";
      environment.DISPATCHARR_ENV = "aio";
      volumes = ["dispatcharr_data:/data"];
      ports = ["${upstream}:9191"];
    };
  };

  # Let the host firewall filter clients rather than publishing a Docker port on the LAN.
  services.caddy = {
    enable = true;
    virtualHosts."http://:9191" = {
      logFormat = null; # Playlist URLs can contain credentials.
      extraConfig = ''
        reverse_proxy ${upstream} {
          header_up X-Real-IP {remote_host}
        }
      '';
    };
  };
}
