import blueprint from "@/data/category-blueprints.json";

type BlueprintEntry = { key: string; group: string };

const blueprintMap = new Map(
  (blueprint as BlueprintEntry[]).map((entry) => [entry.key, entry.group]),
);

export const categoryGroupOptions = Array.from(
  new Set((blueprint as BlueprintEntry[]).map((entry) => entry.group)),
).concat("Other").sort();

export const deriveCategoryGroup = (slug: string) => {
  if (blueprintMap.has(slug)) return blueprintMap.get(slug) ?? "Other";
  for (const [key, group] of blueprintMap.entries()) {
    if (slug.startsWith(key) || key.startsWith(slug)) return group;
  }
  return "Other";
};
