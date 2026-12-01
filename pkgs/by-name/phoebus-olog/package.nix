{
  lib,
  epnixLib,
  fetchFromGitHub,
  jdk25_headless,
  maven,
  makeWrapper,
}:
maven.buildMavenPackage rec {
  pname = "phoebus-olog";
  version = "6.0.3";

  src = fetchFromGitHub {
    owner = "Olog";
    repo = "phoebus-olog";
    tag = "v${version}";
    hash = "sha256-k5bkHKe5g8EFq9L1KMPrBZL9i27CPdW0U4nWHT5YhQ8=";
  };

  patches = [
    # https://github.com/Olog/phoebus-olog/pull/275
    ./fix-maven-plugin-versions.patch
  ];

  mvnJdk = jdk25_headless;
  mvnHash = "sha256-Lh9mFqHFz1BaJATHmrkTczF5nxgPh3PlJTZJiA/nUwU=";
  mvnParameters = "-Dmaven.javadoc.skip=true -Dmaven.source.skip=true -Pdeployable-jar";

  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin
    mkdir -p $out/share/java

    jarName="service-olog-${version}.jar"

    install -Dm644 target/service-olog-${version}.jar $out/share/java

    makeWrapper ${lib.getExe jdk25_headless} $out/bin/${meta.mainProgram} \
      --add-flags "-jar $out/share/java/$jarName"

    runHook postInstall
  '';

  meta = {
    description = "Online logbook for experimental and industrial logging";
    homepage = "https://olog.readthedocs.io/en/latest/";
    mainProgram = "phoebus-olog";
    license = lib.licenses.epl10;
    maintainers = with epnixLib.maintainers; [ minijackson ];
    inherit (jdk25_headless.meta) platforms;
  };
}
