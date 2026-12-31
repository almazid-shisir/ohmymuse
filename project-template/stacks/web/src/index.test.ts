import { expect, test } from "bun:test";
import { status } from "./index";

test("reports ok", () => {
  expect(status()).toBe("ok");
});
