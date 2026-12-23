class Tetherless < Formula
  desc "Use an Android phone's mobile data on a computer as app traffic, not tethering"
  homepage "https://github.com/seeeeeeong/tetherless"
  url "@URL@"
  sha256 "@SHA256@"
  license "Apache-2.0"

  depends_on "sing-box"

  def install
    bin.install "cli/tetherless"
    pkgshare.install "cli/config.example"
  end

  def caveats
    <<~EOS
      Install the Tetherless app on the phone from
        https://github.com/seeeeeeong/tetherless/releases
      then run once:
        tetherless setup
      Before uninstalling, turn automatic mode off:
        tetherless manual
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/tetherless version")
  end
end
