import { expect, Page } from "@playwright/test";

const E2E_EMAIL = process.env.E2E_EMAIL ?? "user@example.com";
const E2E_PASSWORD = process.env.E2E_PASSWORD ?? "123";

export async function loginAsSeedUser(page: Page) {
  await page.goto("/login");
  await expect(page.getByRole("heading", { name: "Sign in" })).toBeVisible();
  await page.getByLabel("Email").fill(E2E_EMAIL);
  await page.getByLabel("Password").fill(E2E_PASSWORD);
  await page.getByRole("button", { name: "Enter Sparrow" }).click();
  await page.waitForURL((url) => url.pathname === "/");
}
