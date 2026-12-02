class Geas < Formula
  desc "Lazy clause generation FlatZinc solver"
  homepage "https://github.com/gkgange/geas/"
  url "https://github.com/gkgange/geas.git",
    revision: "50147419443ea90bcf679f9bdd459bbe0be772f7"
  version "2023-09-06"
  revision 1
  head "https://github.com/gkgange/geas.git", branch: "master"

  # Upstream has no tags. The formula pins a commit.
  livecheck do
    skip "No tagged releases"
  end

  bottle do
    root_url "https://ghcr.io/v2/dekker1/minizinc"
    manifest_sha256 "a26d6cd62eeb35e93f561092be66d4e7403097d30465d529794e988f8cb878b5"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "11b49c061f882275368ddc74ef84e47d90e439e48e58658f387f6275d8bd4a9d"
    sha256 cellar: :any,                 x86_64_linux: "eead6711972415daded10bbeaeb6f852e4975c6481eb13bda4425fe780fb6a29"
  end

  depends_on "opam" => :build
  depends_on "minizinc" => :test

  def install
    inreplace "Makefile" do |s|
      s.gsub!("-march=native", "")
      # - GCC 13+ no longer transitively includes <cstdint>, so force-include.
      # - Clang 19+ rejects the bare `template` keyword; downgrade that diagnostic.
      s.gsub!("--std=c++11", "--std=c++11 -include cstdint -Wno-missing-template-arg-list-after-template-kw")
    end
    Dir.mktmpdir("opamroot") do |opamroot|
      ENV["OPAMROOT"] = opamroot
      ENV["OPAMYES"] = "1"
      ENV["OPAMVERBOSE"] = "1"
      system "opam", "init", "--no-setup", "--disable-sandboxing", "--compiler=4.14.2"
      # Tell opam not to try to install external dependencies
      system "opam", "option", "depext=false"
      modules = %w[
        camlidl
      ]
      system "opam", "exec", "opam", "install", *modules

      ENV.deparallelize { system "opam", "config", "exec", "make" }
    end

    bin.install "fzn/fzn_geas"
    lib.install "libgeas.a"

    # `minizinc` in Homebrew core has its own `share/minizinc/geas` directory,
    # so the library of this formula cannot use that path.
    pkgshare.install "fzn/mznlib"

    (share / "minizinc/solvers").mkpath
    (share / "minizinc/solvers/geas.msc").write <<~EOS
      {
        "id": "org.geas.geas",
        "name": "Geas",
        "description": "Geas LCG solver",
        "version": "#{version}",
        "mznlib": "#{pkgshare}/mznlib",
        "executable": "#{bin}/fzn_geas",
        "tags": ["cp", "lcg", "int", "bool", "float"],
        "stdFlags": ["-a", "-f", "-n", "-r", "-s", "-t"],
        "extraFlags": [],
        "supportsMzn": false,
        "supportsFzn": true,
        "needsSolns2Out": true,
        "needsMznExecutable": false,
        "needsStdlibDir": false,
        "isGUIApplication": false
      }
    EOS
  end

  test do
    (testpath/"test.fzn").write <<~EOS
      var bool: x1;
      solve satisfy;
    EOS
    assert_match "----------", shell_output("#{bin}/fzn_geas test.fzn").strip

    (testpath/"test.mzn").write <<~EOS
      include "globals.mzn";
      array[1..4] of var 1..4: q;
      constraint all_different(q);
      constraint all_different([q[i] + i | i in 1..4]);
      constraint all_different([q[i] - i | i in 1..4]);
      constraint q[1] = 2;
      solve satisfy;
    EOS
    assert_match "q = [2, 4, 1, 3];", shell_output("minizinc --solver org.geas.geas test.mzn")
  end
end
