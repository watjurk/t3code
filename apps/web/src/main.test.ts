import { expect, it, vi } from "vite-plus/test";

vi.mock("./lib/bootError", () => ({ showBootError: vi.fn() }));

// Boots the entry in a fresh page that shares the tab's sessionStorage, as a reload does.
async function bootThenFailLazyChunk(sessionStorage: Map<string, string>) {
  vi.resetModules();
  const reload = vi.fn().mockName("location.reload");
  const page = Object.assign(new EventTarget(), {
    sessionStorage: {
      getItem: (key: string) => sessionStorage.get(key) ?? null,
      setItem: (key: string, value: string) => sessionStorage.set(key, value),
      removeItem: (key: string) => sessionStorage.delete(key),
    },
    location: { reload },
  });
  vi.stubGlobal("window", page);
  const chunkError = new Error("Failed to fetch dynamically imported module");
  vi.doMock("./main", () => {
    page.dispatchEvent(new Event("vite:preloadError", { cancelable: true }));
    return { startup: Promise.reject(chunkError) };
  });
  try {
    const { boot } = await import("./bootstrap");
    const { showBootError } = await import("./lib/bootError");
    await boot;
    return { reload, showBootError, chunkError };
  } finally {
    vi.doUnmock("./main");
    vi.unstubAllGlobals();
  }
}

it("reloads only once when a lazy chunk fails after every boot", async () => {
  const sessionStorage = new Map<string, string>();

  const firstBoot = await bootThenFailLazyChunk(sessionStorage);
  expect(firstBoot.reload).toHaveBeenCalledTimes(1);
  expect(firstBoot.showBootError).not.toHaveBeenCalled();

  const secondBoot = await bootThenFailLazyChunk(sessionStorage);
  expect(secondBoot.reload).not.toHaveBeenCalled();
  expect(secondBoot.showBootError).toHaveBeenCalledExactlyOnceWith(secondBoot.chunkError);
});
