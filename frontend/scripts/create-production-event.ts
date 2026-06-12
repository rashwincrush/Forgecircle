/// <reference types="node" />
import { chromium } from "playwright";
import * as fs from "fs";
import * as path from "path";

function createTestImage(): string {
  const base64 = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==";
  const buffer = Buffer.from(base64, "base64");
  const tmpPath = path.join("/tmp", "prod-event-image.png");
  fs.writeFileSync(tmpPath, buffer);
  return tmpPath;
}

(async () => {
  const browser = await chromium.launch({ headless: false });
  const page = await browser.newPage();

  // Capture browser console logs to diagnose image upload issues
  page.on("console", msg => console.log("BROWSER CONSOLE:", msg.text()));
  page.on("pageerror", err => console.log("BROWSER PAGE ERROR:", err.message));

  // 1. Login
  await page.goto("http://localhost:3001/login");
  await page.waitForLoadState("networkidle");
  // Hide webpack overlay and feedback widgets that intercept clicks
  await page.evaluate("document.querySelectorAll('iframe#webpack-dev-server-client-overlay, .fixed.bottom-4.right-4').forEach(el => el.remove())");

  await page.locator("[data-testid=login-email-input]").fill("ashwinproject2024@gmail.com");
  await page.locator("[data-testid=login-password-input]").fill("Ashwin@12345");
  await page.locator("button[type=submit]").first().click({ force: true });
  await page.waitForTimeout(3000);

  // 2. Go to Create Event
  await page.goto("http://localhost:3001/events/create");
  await page.waitForSelector("[data-testid=create-event-form]", { timeout: 10000 });

  // 3. Production-like event data
  const tomorrow = new Date();
  tomorrow.setDate(tomorrow.getDate() + 1);
  const dateStr = tomorrow.toISOString().split("T")[0];

  await page.locator("[data-testid=event-title-input]").fill("Annual Alumni Networking Night 2026");
  await page.locator("[data-testid=event-description-input]").fill(
    "Join us for the biggest alumni networking event of the year. Connect with fellow graduates, industry leaders, and faculty members. Light refreshments and curated networking sessions included."
  );

  // Date & Time (native inputs)
  await page.locator("[data-testid=event-date-input]").fill(dateStr);
  await page.locator("[data-testid=event-start-time-input]").fill("18:00");
  await page.locator("[data-testid=event-end-time-input]").fill("21:30");

  // Registration deadline (1 day before)
  const deadline = new Date(tomorrow);
  deadline.setDate(deadline.getDate() - 1);
  await page.locator("input[name=registrationDeadline]").fill(deadline.toISOString().split("T")[0]);

  // Location
  await page.locator("[data-testid=event-venue-input]").fill("Taj West End Ballroom");
  await page.locator("[data-testid=event-address-input]").fill("25 Race Course Road, Bangalore 560001");

  // Max attendees
  await page.locator("input[name=maxAttendees]").fill("150");

  // Organizer
  await page.locator("[data-testid=event-organizer-name-input]").fill("Ashwin Kumar");
  await page.locator("[data-testid=event-organizer-email-input]").fill("ashwinproject2024@gmail.com");

  // Upload image
  const testImagePath = createTestImage();
  const fileInput = page.locator("input[data-testid=event-image-input]");
  await fileInput.setInputFiles(testImagePath);
  await page.waitForTimeout(1000);

  // Hide feedback button and webpack overlay that intercept clicks
  await page.evaluate(
    "document.querySelectorAll('.fixed.bottom-4.right-4, iframe#webpack-dev-server-client-overlay').forEach(el => el.remove())"
  );

  // Submit
  const submitBtn = page.locator("button[type=submit]").last();
  await submitBtn.scrollIntoViewIfNeeded();
  await page.waitForTimeout(500);
  await submitBtn.click({ force: true });

  // Wait for navigation to events list
  await page.waitForURL(/.*events.*/, { timeout: 15000 });
  await page.waitForTimeout(2000);

  // Screenshot
  await page.screenshot({ path: "/tmp/playwright-production-event-created.png", fullPage: true });
  console.log("Production event created! Screenshot: /tmp/playwright-production-event-created.png");

  // Cleanup
  fs.unlinkSync(testImagePath);
  await browser.close();
})();
