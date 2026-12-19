{config, ...}: {
  sops.secrets.vaultwarden_admin_token = {
    sopsFile = ../../../secrets/vaultwarden.yaml;
    format = "yaml";
  };

  sops.templates."vaultwarden-env" = {
    content = ''
      ADMIN_TOKEN=${config.sops.placeholder.vaultwarden_admin_token}
    '';
    owner = "vaultwarden";
    group = "vaultwarden";
    mode = "0400";
    restartUnits = ["vaultwarden.service"];
  };

  services.vaultwarden = {
    enable = true;
    backupDir = "/var/backup/vaultwarden";
    dbBackend = "sqlite";
    environmentFile = config.sops.templates."vaultwarden-env".path;
    config = {
      DOMAIN = "https://ancientdad1974.duckdns.org";
      SIGNUPS_ALLOWED = false;
      ROCKET_ADDRESS = "::1";
      ROCKET_PORT = 8222;
    };
  };
}
