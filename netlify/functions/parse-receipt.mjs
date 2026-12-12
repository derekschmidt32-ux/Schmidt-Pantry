export default async (req) => {
  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), { status: 405 });
  }
  const apiKey = process.env.GEMINI_API_KEY;
  if (!apiKey) {
    return new Response(JSON.stringify({ error: "Missing GEMINI_API_KEY in Netlify environment variables" }), { status: 500 });
  }

  try {
    const { imageBase64, mimeType, knownStaples } = await req.json();
    const prompt = `You are parsing a grocery store receipt photo for Schmidt Pantry.
Extract ONLY food and beverage items (filter out paper towels, bath tissue, napkins, soap, serum, trash bags, household goods, tax lines, and discounts).
Return valid JSON with this exact shape:
{
  "store": "Aldi" or "Walmart" or store name,
  "date": "YYYY-MM-DD" (or today if unreadable),
  "items": [
    {
      "raw": "exact line from receipt",
      "name": "clean generic food name without brand names",
      "category": "Dairy & Eggs" | "Produce" | "Meat & Deli" | "Pantry & Dry" | "Frozen" | "Bakery" | "Beverages",
      "price": 3.99,
      "isFood": true,
      "matchSlug": "matching slug from knownStaples or null"
    }
  ]
}
Known staples (slug: name): ${JSON.stringify(knownStaples || [])}`;

    const resp = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${apiKey}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          contents: [{
            parts: [
              { text: prompt },
              { inline_data: { mime_type: mimeType || "image/jpeg", data: imageBase64 } }
            ]
          }],
          generationConfig: { responseMimeType: "application/json" }
        })
      }
    );

    const data = await resp.json();
    const text = data?.candidates?.[0]?.content?.parts?.[0]?.text || "{}";
    return new Response(text, { status: 200, headers: { "Content-Type": "application/json" } });
  } catch (err) {
    return new Response(JSON.stringify({ error: err.message }), { status: 500 });
  }
};
