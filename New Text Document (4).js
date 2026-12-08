// language: javascript, file: worker.js, target: Cloudflare Workers
export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const ua = (request.headers.get("user-agent") || "").toLowerCase();

    // กันคนเปิดลิงก์ตรงๆ ใน Chrome/Edge (Roblox HttpGet จะส่ง Roblox/WinInet)
    const isRoblox = ua.includes("roblox");
    if (!isRoblox) {
      return new Response("Access Denied", { status: 403 });
    }

    if (url.pathname === "/loader/AnimePixelLegends") {
      // ดึงสคริปต์จาก GitHub Private Repo (ใส่ GITHUB_TOKEN ใน Worker Secret) หรือ KV
      const ghRes = await fetch(
        "https://raw.githubusercontent.com/YOUR_USER/YOUR_PRIVATE_REPO/main/apl_kaitun_ui.luau",
        {
          headers: {
            Authorization: `Bearer ${env.GITHUB_TOKEN}`,
            "User-Agent": "cf-worker",
          },
        }
      );
      if (!ghRes.ok) {
        return new Response("-- failed to load script", { status: 502 });
      }
      const script = await ghRes.text();
      return new Response(script, {
        status: 200,
        headers: {
          "content-type": "text/plain; charset=utf-8",
          "cache-control": "no-store",
        },
      });
    }

    return new Response("Not Found", { status: 404 });
  },
};