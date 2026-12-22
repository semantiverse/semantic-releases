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

let
  fetchAsset =
    asset:
    fetchurl {
      url = "https://github.com/semantiverse/semantic-releases/releases/download/v${version}/${asset.name}";
      inherit (asset) hash;
    };
in
stdenv.mkDerivation {
  pname = "semantic";
  inherit version;

  src = fetchAsset archive;

  nativeBuildInputs = [ makeWrapper ] ++ lib.optional stdenv.hostPlatform.isLinux autoPatchelfHook;
  buildInputs = lib.optional stdenv.hostPlatform.isLinux (lib.getLib stdenv.cc.cc);

  dontConfigure = true;
  dontBuild = true;
  # Ship the released binaries as built; stripping would also break macOS signatures.
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 -t $out/bin semantic semantic-agent
    ${lib.optionalString (archive ? helper) ''
      # Semantic runs this static helper from its own directory for sandboxes
      # and for Git operations that need credentials.
      install -Dm755 ${fetchAsset archive.helper} $out/bin/semantic-sandbox-helper
    ''}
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
    ${lib.optionalString (archive ? helper) ''
      $out/bin/semantic-sandbox-helper --version | grep -F ${lib.escapeShellArg version}
    ''}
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
