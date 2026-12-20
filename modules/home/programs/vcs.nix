{ bio, config, lib, pkgs, nixpkgs-unstable, nixpkgsConfig, ... }:
let
  unstable = import nixpkgs-unstable {
    system = pkgs.stdenv.hostPlatform.system;
    config = nixpkgsConfig;
  };

  signingKey = config.vcs.sshSigningKey;

  # Keys that may sign as us, so git/jj can verify signatures locally.
  allowedSigners = pkgs.writeText "allowed_signers" (lib.concatMapStrings (pub:
    let fields = lib.splitString " " (lib.fileContents pub);
    in "${bio.persona.email} namespaces=\"git\" ${lib.elemAt fields 0} ${lib.elemAt fields 1}\n"
  ) [ ../../../keys/jake-air.pub ../../../keys/jake-mini.pub ]);
in
{
  options.vcs.sshSigningKey = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    description = ''
      Public key file used to sign commits over SSH. ssh-keygen finds the private
      half in the agent, or next to it on disk. Null disables signing.
    '';
  };

  config = {
    programs.jujutsu = {
      enable = true;
      package = unstable.jujutsu;
      settings = {
        user = {
          name = bio.persona.name;
          email = bio.persona.email;
        };
        # Sign when pushing rather than on every rewrite: on the air each signature
        # goes through the Proton Pass agent.
        signing = lib.mkIf (signingKey != null) {
          behavior = "drop";
          backend = "ssh";
          key = signingKey;
          backends.ssh.allowed-signers = "${allowedSigners}";
        };
        # Commits to sign when pushing (replaces the deprecated git.sign-on-push).
        revsets.git-sign-on-push = lib.mkIf (signingKey != null) "~signed() & mine()";
      };
    };

    programs.jjui.enable = true;

    programs.git = {
      enable = true;
      signing = lib.mkIf (signingKey != null) {
        format = "ssh";
        signByDefault = true;
        key = signingKey;
      };
      settings = {
        user = {
          name = bio.persona.name;
          email = bio.persona.email;
        };
        github.user = bio.persona.github;
        gpg.ssh.allowedSignersFile = "${allowedSigners}";
        init = { defaultBranch = "main"; };
        rebase = {
          autoStash = true;
          updateRefs = true;
        };
        merge = {
          conflictStyle = "diff3";
        };
        rerere = {
          enabled = true;
        };
        alias = {
          uncommit = "reset HEAD^";
          stack-rebase = "rebase --update-refs";
          stack-fixup = "commit --fixup=HEAD";
          stack-autosquash = "rebase --autosquash --update-refs";
          parent = "show-branch --merge-base";
        };
      };
      ignores = [
        ".DS_Store"
        "**/.claude/settings.local.json"
      ];
    };

    programs.diff-so-fancy = {
      enable = true;
      enableGitIntegration = true;
    };
  };
}
