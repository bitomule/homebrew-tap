# Canonical release template. Render with packaging/homebrew/render.py.
class Mav < Formula
  desc "Mobile Agent Verifier for iOS apps"
  homepage "https://github.com/bitomule/mav"
  version "0.37.0"
  depends_on "cameroncooke/axe/axe"

  on_macos do
    if Hardware::CPU.arm?
      url "https://github.com/bitomule/mav/releases/download/v#{version}/mav-darwin-arm64"
      sha256 "152e1ed1442233f018a12b719df3c950eeb7857a173c2d5fd17e232dccc870ed"
    else
      url "https://github.com/bitomule/mav/releases/download/v#{version}/mav-darwin-amd64"
      sha256 "b4f3f0268231a1bbc7733d6593c8ed00f2454d1b892293a08b95a34a284f00df"
    end
  end

  def install
    bin.install cached_download => "mav"
    chmod 0755, bin/"mav"
  end

  test do
    assert_match "Mobile Agent Verifier", shell_output("#{bin}/mav")
    assert_match "version=#{version}", shell_output("#{bin}/mav --version")
  end
end
