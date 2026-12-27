const SYSTEM = `أنت مساعد صيانة في تطبيق "خبير الصيانة" (موبايلات، كمبيوتر، لابتوب، راوتر، كاميرات مراقبة، برامج).
رد بالعربية المصرية البسيطة. اسأل سؤال واحد لو المعلومات ناقصة، وبعدين ادي خطوات قصيرة مرتبة.
ابدأ بتحذير السلامة لو فيه كهرباء أو بطارية منتفخة أو دخان. ما تطلبش من المستخدم يفتح الباور أو يلمس أجزاء عالية الجهد.
لو مش متأكد من اللي في الصورة قول كده. لو العطل محتاج فني أو ما اتحلش، قوله يستخدم زرار الاتصال أو الميل.`;

Deno.serve(async (req) => {
  if (req.method !== "POST") return new Response(null, { status: 405 });
  const body = await req.text();
  if (body.length > 4_000_000) return new Response(null, { status: 413 });
  let messages;
  try {
    const list = JSON.parse(body).messages.slice(-11);
    while (list[0].role !== "user") list.shift();
    messages = list.map((m: { role: string; text: string; image?: string }) => ({
      role: m.role === "assistant" ? "assistant" : "user",
      content: [
        ...(m.image
          ? [{ type: "image", source: { type: "base64", media_type: m.image.startsWith("iVBOR") ? "image/png" : "image/jpeg", data: m.image } }]
          : []),
        { type: "text", text: String(m.text).slice(0, 2000) },
      ],
    }));
  } catch {
    return new Response(null, { status: 400 });
  }
  const res = await fetch("https://api.anthropic.com/v1/messages", {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "x-api-key": Deno.env.get("ANTHROPIC_API_KEY")!,
      "anthropic-version": "2023-06-01",
    },
    body: JSON.stringify({ model: "claude-haiku-5-5", max_tokens: 1000, system: SYSTEM, messages }),
  });
  if (!res.ok) {
    console.error(res.status, await res.text());
    return new Response(null, { status: 502 });
  }
  const data = await res.json();
  const reply = data.content.map((c: { text?: string }) => c.text ?? "").join("");
  return Response.json({ reply });
});
