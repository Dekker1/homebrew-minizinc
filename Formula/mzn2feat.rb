class Mzn2feat < Formula
  desc "Feature extractor for FlatZinc models"
  homepage "https://github.com/CP-Unibo/mzn2feat"
  url "https://github.com/CP-Unibo/mzn2feat/archive/3f92db18a88ba73403238e0ca6be4e9367f4773d.tar.gz"
  version "2024-03-15"
  sha256 "c5a07a8d4e3d266735302220268bb6e41f136a68e8c3d0bc5c6ee9ec02c8ec2b"
  head "https://github.com/CP-Unibo/mzn2feat.git", branch: "master"

  # The newest tag is from 2018 and misses fixes that portfolio solvers need.
  livecheck do
    skip "No recent tagged releases"
  end

  depends_on "bison" => :build

  uses_from_macos "flex" => :build

  def install
    # Only the FlatZinc extractor is built. The `mzn2feat` wrapper script
    # writes into its own install directory, and `xcsp2mzn` needs libxml++.
    cd "fzn2feat" do
      system "make", "CC=#{ENV.cxx}"
      bin.install "fzn2feat"
      pkgshare.install "features.id", "features.descr"
    end
  end

  test do
    (testpath/"test.fzn").write <<~EOS
      var 1..3: x :: output_var;
      var 1..3: y :: output_var;
      constraint int_lt(x, y);
      solve satisfy;
    EOS
    features = shell_output("#{bin}/fzn2feat test.fzn csv").strip.split(",")
    assert_equal (pkgshare/"features.id").read.split(",").length, features.length
  end
end
