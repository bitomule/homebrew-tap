class Simpool < Formula
  desc "iOS simulator pool broker with flock-guarded slots"
  homepage "https://github.com/bitomule/simpool"
  version "0.37.1"

  on_macos do
    if Hardware::CPU.arm?
      url "https://github.com/bitomule/simpool/releases/download/v#{version}/simpool-darwin-arm64"
      sha256 "e8732a5fd024faac57a54bb89c2892f55b272618fef0b5f8d6d37656616f5b34"
    else
      url "https://github.com/bitomule/simpool/releases/download/v#{version}/simpool-darwin-amd64"
      sha256 "89c29b1f34d4ae579492c8be3e0bbc8a6e0f096b20e59271441adba0154b31ed"
    end
  end

  def install
    bin.install cached_download => "simpool"
    chmod 0755, bin/"simpool"
  end

  # Nothing runs reap on its own, and the pool's health depends on
  # it: with deliberately does not shut simulators down on exit, so
  # on a machine with no schedule the only cleanup that happens is
  # whatever someone types. Measured before this existed: seven pool
  # simulators still booted with no holder, four idle for 25 to 46
  # hours, 24 GB of swap against 18 GB of RAM, disk at 0.1 GB free.
  #
  # --scrub 120 empties a slot's generated caches, logs and
  # temporary files once it has been cold for two hours, keeping
  # the simulator itself. Measured at 1.3-1.9GB per slot. Safe to
  # schedule precisely because it destroys nothing a slot cannot
  # regenerate, which is what separates it from --purge.
  #
  # --purge 5760 deletes a slot (simulator and directory) once it
  # has been cold for four days, so slots a repo stopped using
  # stop piling up: 14 sat 3 to 40 days on one machine, 12 GB.
  # Four days, not two, because a long weekend is ~87 hours and
  # a slot purged over a weekend returns on Monday as a different
  # simulator. Only a free, unleased, unquarantined, shut down
  # slot whose device is named exactly what it must own: never a
  # simulator that is not SIMPOOL_-named.
  #
  # --purge-bazel-test-sims 6h deletes the BAZEL_TEST_* simulators
  # the Bazel Apple test runner leaves behind when a run is cut
  # short: it creates and deletes its simulator within one test
  # action and Bazel's longest test timeout is an hour, so a
  # shut-down one six hours old is a leftover (nine, ~20 GB, one to
  # ten days old, on one machine). Only a shut-down device whose
  # name starts with BAZEL_TEST_: never a booted one, never a
  # runtime.
  #
  # Every minute, --cold 5m shuts down a free simulator five
  # minutes after its last use: each one booted holds ~1 GB of
  # memory, and a cold boot costs ~12s on the next lease. The rest
  # of reap (--max, --scrub, orphaned runtimes, ghosts) takes ~25s
  # and runs only every 30 minutes (--full-every); a minute's pass
  # without it takes 0.3s. No --warm: keeping a simulator booted
  # per group costs a gigabyte each to save those 12s.
  #
  # Shipped as a Homebrew service rather than a plist simpool writes
  # itself: installing something that starts on login is the user's
  # decision, made explicitly with "brew services start simpool",
  # never a side effect of installing a binary.
  service do
    run [opt_bin/"simpool", "reap", "--purge-orphan-runtimes", "--cold", "5m", "--full-every", "30m", "--scrub", "120", "--purge", "5760", "--purge-bazel-test-sims", "6h"]
    run_type :interval
    interval 60
    log_path "/tmp/simpool-reap.log"
    error_log_path "/tmp/simpool-reap.log"
  end

  test do
    assert_match "simpool", shell_output("#{bin}/simpool status 2>&1", 0)
    # Not just that it runs: that the binary Homebrew installed
    # reports the version Homebrew thinks it installed. An
    # unstamped build says "dev", which would fail here rather
    # than shipping a copy that cannot identify itself.
    assert_equal "v#{version}", shell_output("#{bin}/simpool version --short").strip
  end
end
