{
  config,
  epnixLib,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.phoebus-alarm-server;
  settingsFormat = pkgs.formats.javaProperties { };
  configFile = settingsFormat.generate "phoebus-alarm-server.properties" cfg.settings;
  configLocation = "phoebus/alarm-server/application.properties";
in
{
  options.services.phoebus-alarm-server = {
    enable = lib.mkEnableOption ''
      the Phoebus Alarm server

      By default this option will also enable the phoebus-alarm-logger service.
      Set {nix:option}`services.phoebus-alarm-logger.enable` to `false` to disable it'';

    openFirewall = lib.mkOption {
      description = ''
        Open the firewall for all Phoebus Alarm related services.

        This uses the port numbers configured in each related NixOS module.

        Included services:

        - Phoebus Alarm Logger (if not disabled)

        :::{warning}
        This opens the firewall on all network interfaces.
        :::
      '';
      type = lib.types.bool;
      default = false;
    };

    path = lib.mkOption {
      description = ''
        Extra packages to add
        to the PATH of the `phoebus-alarm-server.service` systemd unit.

        These packages may be used as commands configured in individual alarms.
      '';
      type =
        with lib.types;
        listOf (oneOf [
          package
          str
        ]);
      default = [ ];
      example = lib.literalExpression ''
        [
          (pkgs.writeShellApplication {
            # Name of the command
            name = "phoebus-alarm-send-alert";
            # Make your script depend on the 'curl' package
            runtimeInputs = [ pkgs.curl ];
            # Content of the script
            text = '''
              # If "*" is given as argument in the configuration,
              # the first argument is the PV name
              ALARM_PV="$1"
              # and the second argument is the alarm severity
              ALARM_SEVERITY="$2"

              curl -sSfL "https://my-server.example.com/api/alarm/webhook" \
                -X POST \
                --header "Content-Type: application/json" \
                -d '{"pv": "'$ALARM_PV'", "severity": "'$ALARM_SEVERITY'"}'
            ''';
          })
        ]
      '';
    };

    settings = lib.mkOption {
      description = ''
        Configuration for the Phoebus Alarm Server.

        These options will be put into a `.properties` file.

        Note that options containing a "." must be quoted.
      '';
      default = { };
      type = lib.types.submodule {
        freeformType = settingsFormat.type;
        options = {
          "org.phoebus.pv.ca/addr_list" = lib.mkOption {
            description = ''
              Channel Access address list.

              Use `lib.mkForce` to override values from {nix:option}`environment.epics.ca_addr_list`.
            '';
            # Separated by spaces -> toString
            type = with lib.types; coercedTo (listOf str) toString str;
            defaultText = lib.literalExpression ''
              if config.environment.epics.enable
              then config.environment.epics.ca_addr_list
              else [];
            '';
          };

          "org.phoebus.pv.ca/auto_addr_list" = lib.mkOption {
            description = ''
              Derive the CA address list from the available network interfaces.

              Use `lib.mkForce` to override values from {nix:option}`environment.epics.ca_auto_addr_list`.
            '';
            type = with lib.types; coercedTo bool lib.boolToString str;
            defaultText = lib.literalExpression ''
              if config.environment.epics.enable
              then config.environment.epics.ca_auto_addr_list
              else [];
            '';
          };

          "org.phoebus.pv.pva/epics_pva_addr_list" = lib.mkOption {
            description = ''
              pvAccess address list.

              Use `lib.mkForce` to override values from {nix:option}`environment.epics.pva_addr_list`.
            '';
            # Separated by spaces -> toString
            type = with lib.types; coercedTo (listOf str) toString str;
            defaultText = lib.literalExpression ''
              if config.environment.epics.enable
              then config.environment.epics.pva_addr_list
              else [];
            '';
          };

          "org.phoebus.pv.pva/epics_pva_auto_addr_list" = lib.mkOption {
            description = ''
              Derive the pvAccess address list from the available network interfaces.

              Use `lib.mkForce` to override values from {nix:option}`environment.epics.pva_auto_addr_list`.
            '';
            type = with lib.types; coercedTo bool lib.boolToString str;
            defaultText = lib.literalExpression ''
              if config.environment.epics.enable
              then config.environment.epics.pva_auto_addr_list
              else [];
            '';
          };

          "org.phoebus.applications.alarm/server" = lib.mkOption {
            description = "Kafka server host:port";
            type = lib.types.str;
          };

          # Waiting for: https://github.com/ControlSystemStudio/phoebus/issues/2843
          #
          #"org.phoebus.applications.alarm/config_name" = lib.mkOption {
          #  description = ''
          #    Name of alarm tree root.
          #    Will be used as the name for the Kafka topic.
          #  '';
          #  type = lib.types.str;
          #  # TODO: bug? From the code it seems that specifying multiple topics
          #  # here with create_topics will have issues (AlarmServerMain.java:654)
          #  default = "Accelerator";
          #};

          "org.phoebus.applications.alarm/config_names" = lib.mkOption {
            description = ''
              Names of selectable alarm configurations.

              Will be used as the name for the Kafka topic.
            '';
            type = with lib.types; coercedTo (listOf str) (lib.concatStringsSep ",") str;
            # TODO: bug? From the code it seems that specifying multiple topics
            # here with create_topics will have issues (AlarmServerMain.java:654)
            default = [ "Accelerator" ];
          };

          # Email options:
          # ---

          "org.phoebus.email/mailhost" = lib.mkOption {
            description = ''
              The SMTP server host.

              If set to `"DISABLE"` (the default), email support is disabled.
            '';
            type = lib.types.str;
            default = "DISABLE";
          };

          "org.phoebus.email/mailport" = lib.mkOption {
            description = ''
              The SMTP server port.
            '';
            type = with lib.types; coercedTo port toString str;
            default = 25;
          };

          "org.phoebus.email/username" = lib.mkOption {
            description = ''
              Username for authenticating to the SMTP server.
            '';
            type = lib.types.str;
            default = "";
          };

          "org.phoebus.email/password" = lib.mkOption {
            description = ''
              Password for authenticating to the SMTP server.

              :::{note}
              The password will be put in plaintext,
              in the world-readable `/nix/store`.
              :::
            '';
            type = lib.types.str;
            default = "";
          };

          "org.phoebus.email/from" = lib.mkOption {
            description = ''
              Default address to be used for the email field {mailheader}`From`.

              If left empty, then the last used from address is used.
            '';
            type = lib.types.str;
            default = "";
          };

          # Command options:
          # ---

          "org.phoebus.applications.alarm/command_directory" = lib.mkOption {
            description = ''
              Directory used for executing commands.

              May use Java system properties like this: `$(prop_name)`.
            '';
            type = lib.types.str;
            default = "/var/lib/phoebus-alarm-server";
          };
        };
      };
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !(lib.hasInfix "," cfg.settings."org.phoebus.applications.alarm/config_names");
        message = "Phoebus Alarm Server doesn't support multiple topics, yet";
      }
    ];

    services.phoebus-alarm-server.settings = {
      "org.phoebus.pv.ca/addr_list" =
        if config.environment.epics.enable then config.environment.epics.ca_addr_list else [ ];
      "org.phoebus.pv.ca/auto_addr_list" =
        if config.environment.epics.enable then config.environment.epics.ca_auto_addr_list else true;
      "org.phoebus.pv.pva/epics_pva_addr_list" =
        if config.environment.epics.enable then config.environment.epics.pva_addr_list else [ ];
      "org.phoebus.pv.pva/epics_pva_auto_addr_list" =
        if config.environment.epics.enable then config.environment.epics.pva_auto_addr_list else true;
    };

    environment = {
      etc."${configLocation}".source = configFile;
      # Useful for importing alarm sets
      systemPackages = [ pkgs.epnix.phoebus-alarm-server ];
    };

    systemd.services.phoebus-alarm-server = {
      description = "Phoebus Alarm Server";
      inherit (cfg) path;

      wantedBy = [ "multi-user.target" ];
      # If the user has installed a Kafka server,
      # it's probably going to be using it.
      after = [ "apache-kafka.service" ];

      environment.JAVA_OPTS = "-Dphoebus.user=/var/lib/phoebus-alarm-server";
      restartTriggers = [ config.environment.etc."${configLocation}".source ];

      serviceConfig = {
        ExecStart = "${lib.getExe pkgs.epnix.phoebus-alarm-server} -noshell -settings /etc/${configLocation}";
        Type = "exec";
        Restart = "always";
        DynamicUser = true;

        StateDirectory = "phoebus-alarm-server";
        ConfigurationDirectory = "phoebus/alarm-server::ro";

        BindReadOnlyPaths = [
          # /etc/phoebus/alarm-server/* are symbolic links to /etc/static/phoebus/alarm-server/*
          # and we want them in the chroot
          "/etc/static/phoebus/alarm-server"
          # Phoebus needs the hostname
          "${config.environment.etc."hosts".source}:/etc/hosts"
          "${
            config.environment.etc."ssl/certs/ca-certificates.crt".source
          }:/etc/ssl/certs/ca-certificates.crt"
          "/etc/resolv.conf"
          "/etc/nsswitch.conf"
        ];

        # Not set because since we have a chroot,
        # setting it to `true` would *add* `/dev`, `/proc`, etc., to the chroot.
        # PrivateDevices = true;
        # ProtectHome = true;
        # ProtectHostname = true;
        # ProtectKernelModules = true;
        # ProtectKernelTunables = true;
        # ProtectProc = "invisible";
        # ProtectSystem = "strict";

        # Sandboxing
        LockPersonality = true;
        ProtectClock = true;
        ProtectKernelLogs = true;
        RestrictAddressFamilies = [
          "AF_INET"
          "AF_INET6"
        ];
        RestrictNamespaces = true;

        # Capabilities
        CapabilityBoundingSet = "";

        # System call filtering
        SystemCallArchitectures = "native";
        SystemCallFilter = [
          "@system-service"
          "~@privileged"
          "~@resources"
        ];
        SystemCallErrorNumber = "EPERM";
      };
      confinement = {
        enable = true;
        mode = "chroot-only";
        packages = [ configFile ] ++ cfg.path;
      };
    };

    services.phoebus-alarm-logger = {
      enable = lib.mkDefault true;
      openFirewall = lib.mkIf cfg.openFirewall (lib.mkDefault true);
    };
  };

  meta.maintainers = with epnixLib.maintainers; [ minijackson ];
}
