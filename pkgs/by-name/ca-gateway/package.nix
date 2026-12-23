{
  epnixLib,
  mkEpicsPackage,
  fetchFromGitHub,
  fetchpatch2,
  python3Packages,
  pcre2,
  pcas,
}:
mkEpicsPackage (finalAttrs: {
  pname = "ca-gateway";
  version = "2.2.0";
  varname = "CA_GATEWAY";

  src = fetchFromGitHub {
    owner = "epics-extensions";
    repo = "ca-gateway";
    tag = "v${finalAttrs.version}";
    hash = "sha256-VJdU0dPS+bS8Xly5s2nhK6g5Gtn5JAGQShLB1F4w21I=";
  };

  patches = [
    (fetchpatch2 {
      name = "fix-linux-x86_64-to-linux-aarch64-cross-compilation.patch";
      url = "https://github.com/epics-extensions/ca-gateway/commit/46a3093c122c2d7f658f4ef0224b7011bd6072b4.patch?full_index=1";
      hash = "sha256-kBwhmn9rC0XoUmfLkfPXIYmUaJciq3KuSyIzEETsJtQ=";
    })
  ];

  nativeBuildInputs = [ pcre2 ];
  buildInputs = [
    pcre2
    pcas
  ];

  local_config_site.USE_PCRE2 = "YES";

  # Needs pyepics
  doCheck = false;
  checkInputs = [ python3Packages.nose ];

  meta = {
    description = "Channel Access PV gateway";
    homepage = "https://epics.anl.gov/extensions/gateway/";
    mainProgram = "gateway";
    license = epnixLib.licenses.epics;
    maintainers = with epnixLib.maintainers; [ minijackson ];
  };
})
