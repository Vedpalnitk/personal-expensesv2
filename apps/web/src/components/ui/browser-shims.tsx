"use client";

import { useEffect } from "react";

export function BrowserShims() {
  useEffect(() => {
    if (typeof window === "undefined") return;
    const target = window as typeof window & {
      ResizeObserver?: typeof ResizeObserver;
      IntersectionObserver?: typeof IntersectionObserver;
    };

    if (typeof target.ResizeObserver === "undefined") {
      target.ResizeObserver = class ResizeObserver {
        observe() {}
        unobserve() {}
        disconnect() {}
      };
    }

    if (typeof target.IntersectionObserver === "undefined") {
      target.IntersectionObserver = class IntersectionObserver {
        readonly root: Element | null = null;
        readonly rootMargin: string = "0px";
        readonly thresholds: readonly number[] = [0];
        constructor(_callback: IntersectionObserverCallback, _options?: IntersectionObserverInit) {}
        observe() {}
        unobserve() {}
        disconnect() {}
        takeRecords(): IntersectionObserverEntry[] {
          return [];
        }
      };
    }

  }, []);

  return null;
}
