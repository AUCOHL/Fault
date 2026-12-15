{
  lib,
  click,
  libparse,
  fetchFromGitHub,
  buildPythonPackage,
  poetry-core,
  setuptools,
  immutabledict,
  pytest,
  coverage,
  pyosys,
  quaigh,
  antlr4_9,
  antlr4_9-runtime,
  pytestCheckHook,
  pythonRelaxDepsHook,
}:
buildPythonPackage (finalAttrs: {
  name = "nl2bench";
  version = "0.14.0";
  format = "pyproject";

  src = fetchFromGitHub {
    owner = "donn";
    repo = "nl2bench";
    rev = finalAttrs.version;
    hash = "sha256-fLUt9LqihtlZJVN6WN7zzx9UiW5ssSxY15MI+BPjo3U=";
  };

  nativeBuildInputs = [
    poetry-core
    antlr4_9
  ];

  nativeCheckInputs = [
    pytest
    quaigh
    pytestCheckHook
    pythonRelaxDepsHook
  ];

  dependencies = [
    antlr4_9-runtime
    click
    libparse
    immutabledict
    pyosys
  ];

  doCheck = true; # OoMs in CI

  preBuild = ''
    make parsers
  '';
  
  pythonRelaxDeps =  [ "lln_libparse" "pyosys" ];
  pythonRemoveDeps = [ "pyosys" ];

  meta = {
    description = "converts a subset of the Verilog language commonly used for Netlists to the Bench format";
    mainProgram = "nl2bench";
    license = lib.licenses.asl20;
    platforms = lib.platforms.all;
  };
})
