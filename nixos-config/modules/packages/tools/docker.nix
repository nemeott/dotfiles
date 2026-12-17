{ pkgs, username, ... }:

# ! TODO: Fix this (I think it happens during a version upgrade since symlink becomes outdated and then garbage collected)

# NOTE: If `systemctl --user start docker` fails with "Unit docker.service not found",
# * but `ls ~/.config/systemd/user/docker.service` shows a symlink, the symlink target is stale (garbage-collected).
# * Fix: `rm ~/.config/systemd/user/docker.service && systemctl --user enable docker && systemctl --user start docker`


{
  virtualisation.docker = {
    # Disable the system wide Docker daemon
    enable = true; # TODO: Off?

    rootless = {
      enable = true;
      setSocketVariable = true;
    };
  };

  environment.systemPackages = with pkgs; [
    gnumake
    docker
    docker-compose
    git
  ];

  users.users.${username} = {
    subUidRanges = [
      {
        startUid = 100000;
        count = 65536;
      }
    ];

    subGidRanges = [
      {
        startGid = 100000;
        count = 65536;
      }
    ];
  };
}
