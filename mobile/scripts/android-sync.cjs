// `npm run sync:android`: copies capacitor.config.json into the Android project, then tags Android traffic as
// android_app (the shared config's server.url says ios_app, used by the iPhone app).
const { execSync } = require("child_process")
const fs = require("fs")
execSync("npx cap sync android", { stdio: "inherit" })
const p = "android/app/src/main/assets/capacitor.config.json"
const c = JSON.parse(fs.readFileSync(p, "utf8"))
c.server.url = c.server.url.replace("utm_source=ios_app", "utm_source=android_app")
fs.writeFileSync(p, JSON.stringify(c, null, "\t") + "\n")
console.log("Android start URL:", c.server.url)
