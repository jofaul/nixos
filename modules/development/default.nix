{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.jofaul.development;
  # read the Home Manager development.java flag of my user, if HM is set up on this machine
  hmJava = lib.attrByPath [
    "home-manager"
    "users"
    "jonathan"
    "jofaul"
    "programs"
    "development"
    "java"
  ] false config;
in
{
  options.jofaul.development = {
    java.enable = lib.mkEnableOption "private Java SDKs under /etc/dev" // {
      default = hmJava;
    };
  };

  config = lib.mkIf cfg.java.enable {
    environment.etc = {
      "dev/jdk_21".source = "${pkgs.jdk21}/lib/openjdk";
      "dev/jdk_25".source = "${pkgs.jdk25}/lib/openjdk";
      "dev/maven".source = "${pkgs.maven}/maven";
      "dev/gradle".source = "${pkgs.gradle}/lib/gradle";
    };

    # mkDefault so the work module's JAVA_HOME (bettertec JDK) wins on canephora
    environment.variables = {
      JAVA_HOME = lib.mkDefault "/etc/dev/jdk_25";
      GRADLE_LOCAL_JAVA_HOME = lib.mkDefault "/etc/dev/jdk_25";
    };
  };
}
