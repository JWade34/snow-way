require "test_helper"

# The first inline script on every page loads Stay22 (affiliate links), the link guard and analytics. One bad call
# near its top stops all of it: 12/4 to 12/5, posthog.register ran before posthog.init created it.
class PageScriptsTest < ActionDispatch::IntegrationTest
  test "analytics properties are registered only after posthog.init, so the page script can't stop early" do
    get "/"
    html = response.body
    init_at = html.index("posthog.init(")
    assert init_at, "the page starts analytics"
    assert_nil html[0...init_at].index("posthog.register("), "posthog.register is called before posthog.init"
    assert_includes html, "lma.stay22.com/letmeallez.js", "Stay22 still loads"
  end

  # Runs the script for real (Node, when it's installed) with a tiny stand-in browser: it must finish without an
  # error and set up its listeners. Catches mistakes like a call on the analytics stub or a missing semicolon.
  test "the first page script runs to the end" do
    skip "node not installed" unless system("which node > /dev/null 2>&1")
    get "/"
    script = response.body.scan(%r{<script>(.*?)</script>}m).flatten.find { |s| s.include?("snowwaySuper") }
    assert script
    harness = <<~JS
      const listeners = []; globalThis.window = globalThis;
      globalThis.document = { createElement(){ return {} }, getElementsByTagName(){ return [{ parentNode: { insertBefore(){} } }] },
        readyState: 'complete', addEventListener(){}, documentElement: { classList: { contains(){ return false } } },
        querySelectorAll(){ return [] }, head: { appendChild(){} } };
      window.addEventListener = (t) => listeners.push(t); window.matchMedia = () => ({ matches: false });
      window.navigator = { standalone: false }; globalThis.location = { origin: 'https://snowway.app' };
      window.MutationObserver = function () { this.observe = function () {} };
      require('vm').runInThisContext(require('fs').readFileSync(process.argv[2], 'utf8'));
      if (listeners.length < 8) { console.error('only ' + listeners.length + ' listeners'); process.exit(1) }
    JS
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, "page.js"), script)
      File.write(File.join(dir, "run.js"), harness)
      out = `node #{File.join(dir, "run.js")} #{File.join(dir, "page.js")} 2>&1`
      assert $?.success?, "the page script stopped early: #{out}"
    end
  end
end
