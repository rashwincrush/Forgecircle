export async function callGroq(
  prompt: string,
  model: "llama-3.3-70b-versatile" | "llama-3.1-8b-instant" = "llama-3.3-70b-versatile",
  maxTokens = 1000,
  temperature = 0.3
): Promise<any> {
  const apiKey = Deno.env.get("GROQ_API_KEY");
  if (!apiKey) {
    throw new Error("GROQ_API_KEY environment variable not set");
  }

  const response = await fetch("https://api.groq.com/openai/v1/chat/completions", {
    method: "POST",
    headers: {
      "Authorization": `Bearer ${apiKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      model,
      messages: [{ role: "user", content: prompt }],
      temperature,
      max_tokens: maxTokens,
    }),
  });

  if (!response.ok) {
    const errorBody = await response.json().catch(() => ({}));
    throw new Error(
      `Groq API error ${response.status}: ${errorBody?.error?.message || response.statusText}` 
    );
  }

  const data = await response.json();
  const content = data.choices?.[0]?.message?.content ?? "";

  // Attempt JSON parse — strip markdown fences if present
  const cleaned = content
    .replace(/^```json\s*/i, "")
    .replace(/^```\s*/i, "")
    .replace(/\s*```$/i, "")
    .trim();

  try {
    return JSON.parse(cleaned);
  } catch {
    // Return raw string if not valid JSON
    return { raw: content };
  }
}
