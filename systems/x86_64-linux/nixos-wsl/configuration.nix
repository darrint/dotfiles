# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).
# NixOS-WSL specific options are documented on the NixOS-WSL repository:
# https://github.com/nix-community/NixOS-WSL
{ inputs, pkgs, ... }:
{
  imports = [
    inputs.nixos-wsl.nixosModules.default
  ];

  wsl.enable = true;
  # WSL 2.9.8+ generates wsl-mnt-guard.service with ExecStart=/bin/true.
  # This pin of NixOS-WSL does not ship that path, so switch exits 4.
  wsl.extraBin = [ { src = "${pkgs.coreutils}/bin/true"; } ];
  wsl.defaultUser = "darrint";
  wsl.wslConf.interop.appendWindowsPath = false;
  wsl.useWindowsDriver = true;

  # Python webbrowser (aws, gh) only splits BROWSER into command+args when it
  # contains %s. Absolute path: appendWindowsPath is false, and wslview is gone.
  environment.variables.BROWSER = "/mnt/c/Windows/System32/rundll32.exe url.dll,FileProtocolHandler %s";
  virtualisation.docker.enable = true;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It's perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "24.05"; # Did you read the comment?

  darrint.user.extraGroups = [ "docker" ];
  # Existing WSL account is uid 1001; HM activation fails if config expects 1000
  darrint.user.uid = 1001;
  # Start darrint's systemd user services (the officeagent3 stack) when the
  # WSL VM boots, rather than waiting for the first terminal to log in.
  users.users.darrint.linger = true;

  darrint.netbird.useRoutingFeatures = "none";
  darrint.netbird.useUserSpaceWireguard = true;
}
