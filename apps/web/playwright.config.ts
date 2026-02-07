import { defineConfig, devices } from "@playwright/test";

const PORT = process.env.PORT ?? "5001";
const baseURL = process.env.PLAYWRIGHT_BASE_URL ?? `http://localhost:${PORT}`;

export default defineConfig({
  testDir: "../../tests/e2e",
  fullyParallel: true,
  timeout: 120 * 1000,
  expect: {
    timeout: 5 * 1000,
  },
  reporter: process.env.CI ? "github" : "list",
  use: {
    baseURL,
    trace: "on-first-retry",
    video: "retain-on-failure",
  },
  projects: [
    {
      name: "chromium",
      use: {
        ...devices["Desktop Chrome"],
        channel: "chrome",
        launchOptions: {
          args: ["--disable-crashpad"],
        },
      },
    },
  ],
});
