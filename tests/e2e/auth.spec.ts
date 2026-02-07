import { test, expect } from "@playwright/test";

test.describe("Auth session sanity", () => {
  test("redirects to login when no session", async ({ page }) => {
    await page.goto("/");
    await expect(page).toHaveURL(/\/login$/);
    await expect(page.getByRole("heading", { name: "Sign in" })).toBeVisible();
  });

  test("toggles create user form", async ({ page }) => {
    await page.goto("/login");
    await expect(page.getByRole("heading", { name: "Sign in" })).toBeVisible();
    await page.getByRole("button", { name: "Create user" }).click();
    await expect(page.getByRole("heading", { name: "Create user" })).toBeVisible();
    await expect(page.getByPlaceholder("User name")).toBeVisible();
    await expect(page.getByRole("button", { name: "Send verification code" })).toBeVisible();
  });
});
