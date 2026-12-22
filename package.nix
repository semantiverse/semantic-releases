{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  libjxl,
  version,
  archive,
}:

stdenv.mkDerivation {
  pname = "semantic";
  inherit version;

  src = fetchurl {
    url = "https://github.com/semantiverse/semantic-releases/releases/download/v${version}/${archive.name}";
    inherit (archive) hash;
  };

  nativeBuildInputs = [ makeWrapper ] ++ lib.optional stdenv.hostPlatform.isLinux autoPatchelfHook;
  buildInputs = lib.optional stdenv.hostPlatform.isLinux (lib.getLib stdenv.cc.cc);

  dontConfigure = true;
  dontBuild = true;
  # Ship the released binaries as built; stripping would also break macOS signatures.
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 -t $out/bin semantic semantic-agent
    install -Dm644 -t $out/share/doc/semantic README.md build-info.json
    cp -r third-party-licenses $out/share/doc/semantic/
    # cjxl enables lossless JPEG XL conversion of uploads.
    wrapProgram $out/bin/semantic --prefix PATH : ${lib.makeBinPath [ libjxl ]}
    runHook postInstall
  '';

  doInstallCheck = stdenv.buildPlatform.canExecute stdenv.hostPlatform;
  installCheckPhase = ''
    runHook preInstallCheck
    HOME=$TMPDIR $out/bin/semantic --version | grep -F ${lib.escapeShellArg version}
    runHook postInstallCheck
  '';

  meta = {
    description = "Self-hosted workspace for documents, files, tasks and AI agents";
    homepage = "https://github.com/semantiverse/semantic-releases";
    mainProgram = "semantic";
    platforms = [ stdenv.hostPlatform.system ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
