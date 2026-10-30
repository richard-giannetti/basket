// Starter emoji catalog and family categories copied into every new household
// (docs/04-functional-requirements.md "Tap-to-add catalog"). Households can edit or hide them.

/** Bump when new seed items are added so existing households get them via ensureCatalog. */
export const CATALOG_VERSION = 1;

export interface SeedCategory {
  id: string;
  name: string;
  emoji: string;
  sortIndex: number;
}

/** In roughly the order you walk a Spanish supermarket. */
export const CATEGORIES: SeedCategory[] = [
  { id: "fruitveg", name: "Fruit & veg", emoji: "🥦", sortIndex: 0 },
  { id: "bakery", name: "Bakery & breakfast", emoji: "🥖", sortIndex: 1 },
  { id: "meatfish", name: "Meat & fish", emoji: "🥩", sortIndex: 2 },
  { id: "dairy", name: "Dairy & eggs", emoji: "🧀", sortIndex: 3 },
  { id: "pantry", name: "Pantry", emoji: "🍝", sortIndex: 4 },
  { id: "frozen", name: "Frozen", emoji: "🧊", sortIndex: 5 },
  { id: "drinks", name: "Drinks", emoji: "🥤", sortIndex: 6 },
  { id: "baby", name: "Baby", emoji: "👶", sortIndex: 7 },
  { id: "kids", name: "Kids & toddler", emoji: "🧒", sortIndex: 8 },
  { id: "health", name: "Health & pharmacy", emoji: "💊", sortIndex: 9 },
  { id: "toiletries", name: "Toiletries", emoji: "🪥", sortIndex: 10 },
  { id: "household", name: "Household & cleaning", emoji: "🧼", sortIndex: 11 },
  { id: "gifts", name: "Gifts & parties", emoji: "🎁", sortIndex: 12 },
  { id: "other", name: "Other", emoji: "🛒", sortIndex: 13 },
];

export interface SeedItem {
  id: string;
  name: string;
  emoji: string;
  categoryId: string;
  variant?: string;
  defaultRestockDays?: number;
}

type Row = [name: string, emoji: string, extra?: { variant?: string; restock?: number }];

const rows: Record<string, Row[]> = {
  fruitveg: [
    ["Aubergine", "🍆"], ["Tomatoes", "🍅"], ["Bananas", "🍌"], ["Avocado", "🥑"], ["Onions", "🧅"],
    ["Garlic", "🧄"], ["Potatoes", "🥔"], ["Carrots", "🥕"], ["Lettuce", "🥬"], ["Cucumber", "🥒"],
    ["Peppers", "🫑"], ["Courgette", "🥒"], ["Broccoli", "🥦"], ["Spinach", "🥬"], ["Mushrooms", "🍄"],
    ["Lemons", "🍋"], ["Oranges", "🍊"], ["Apples", "🍎"], ["Pears", "🍐"], ["Strawberries", "🍓"],
    ["Grapes", "🍇"], ["Watermelon", "🍉"], ["Peaches", "🍑"], ["Mandarins", "🍊"], ["Sweet potato", "🍠"],
  ],
  bakery: [
    ["Bread", "🍞"], ["Baguette", "🥖"], ["Croissants", "🥐"], ["Sliced bread", "🍞"], ["Tortillas", "🫓"],
    ["Cereal", "🥣"], ["Oats", "🥣"], ["Jam", "🍓"], ["Biscuits", "🍪"], ["Magdalenas", "🧁"],
  ],
  meatfish: [
    ["Chicken breast", "🍗"], ["Whole chicken", "🐔"], ["Mince", "🥩"], ["Pork chops", "🥩"], ["Sausages", "🌭"],
    ["Jamón serrano", "🥓"], ["Chorizo", "🌭"], ["Salmon", "🐟"], ["Hake", "🐟"], ["Prawns", "🦐"], ["Tuna steak", "🐟"],
  ],
  dairy: [
    ["Milk", "🥛"], ["Eggs", "🥚"], ["Butter", "🧈"], ["Cheese", "🧀"], ["Manchego", "🧀"],
    ["Yogurt", "🥛"], ["Greek yogurt", "🥛"], ["Cream", "🥛"], ["Mozzarella", "🧀"],
  ],
  pantry: [
    ["Pasta", "🍝"], ["Rice", "🍚"], ["Olive oil", "🫒"], ["Sunflower oil", "🌻"], ["Flour", "🌾"],
    ["Sugar", "🍬"], ["Salt", "🧂"], ["Chickpeas", "🫘"], ["Lentils", "🫘"], ["Tinned tomatoes", "🥫"],
    ["Tinned tuna", "🥫"], ["Honey", "🍯"], ["Peanut butter", "🥜"], ["Nuts", "🥜"], ["Olives", "🫒"],
    ["Crisps", "🍟"], ["Chocolate", "🍫"], ["Vinegar", "🍶"],
  ],
  frozen: [
    ["Frozen peas", "🫛"], ["Fish fingers", "🐟"], ["Ice cream", "🍨"], ["Frozen pizza", "🍕"],
    ["Frozen spinach", "🥬"], ["Croquetas", "🧆"],
  ],
  drinks: [
    ["Water", "💧"], ["Sparkling water", "🫧"], ["Coffee", "☕"], ["Tea", "🍵"], ["Orange juice", "🧃"],
    ["Wine", "🍷"], ["Beer", "🍺"], ["Cava", "🍾"], ["Gazpacho", "🥣"], ["Oat milk", "🥛"],
  ],
  baby: [
    ["Nappies", "🧷", { variant: "Size 4", restock: 7 }], ["Wipes", "🧻", { restock: 7 }],
    ["Formula", "🍼", { variant: "Stage 2", restock: 9 }], ["Baby food pouches", "🥣"], ["Baby cereal", "🥣"],
    ["Bottles", "🍼"], ["Teats", "🍼"], ["Nappy cream", "🧴"], ["Bibs", "👶"], ["Baby shampoo", "🧴"],
    ["Nappy bags", "🛍️"], ["Dummies", "👶"],
  ],
  kids: [
    ["Kids' yogurts", "🥛"], ["Snacks", "🍘"], ["Juice boxes", "🧃"], ["Fruit pouches", "🍎"], ["Crayons", "🖍️"],
    ["Sun cream", "🧴"], ["Plasters", "🩹"], ["Rice cakes", "🍘"], ["Kids' toothpaste", "🪥"], ["Colouring book", "📒"],
  ],
  health: [
    ["Children's paracetamol", "💊"], ["Children's ibuprofen", "💊"], ["Saline drops", "💧"],
    ["Thermometer covers", "🌡️"], ["Vitamins", "💊"], ["Paracetamol", "💊"], ["Ibuprofen", "💊"],
    ["Antihistamine", "💊"], ["Hand sanitiser", "🧴"], ["Mosquito repellent", "🦟"],
  ],
  toiletries: [
    ["Shampoo", "🧴"], ["Conditioner", "🧴"], ["Shower gel", "🧼"], ["Soap", "🧼"], ["Toothpaste", "🪥"],
    ["Toothbrushes", "🪥"], ["Deodorant", "🧴"], ["Razors", "🪒"], ["Cotton pads", "⚪"], ["Toilet roll", "🧻"],
    ["Tissues", "🤧"], ["Sanitary pads", "🌸"],
  ],
  household: [
    ["Washing powder", "🧺"], ["Fabric softener", "🧺"], ["Dishwasher tabs", "🍽️"], ["Washing-up liquid", "🧽"],
    ["Sponges", "🧽"], ["Bin bags", "🗑️"], ["Kitchen roll", "🧻"], ["Bleach", "🧴"], ["Surface spray", "🧴"],
    ["Foil", "🥡"], ["Cling film", "🥡"], ["Light bulbs", "💡"], ["Batteries", "🔋"],
  ],
  gifts: [
    ["Birthday present", "🎁"], ["Birthday card", "💌"], ["Candles", "🕯️"], ["Wrapping paper", "🎀"],
    ["Balloons", "🎈"], ["Party plates", "🥳"],
  ],
};

export function slug(name: string): string {
  return name
    .toLowerCase()
    .normalize("NFD")
    .replace(/[̀-ͯ]/g, "")
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-|-$/g, "");
}

export const CATALOG: SeedItem[] = Object.entries(rows).flatMap(([categoryId, items]) =>
  items.map(([name, emoji, extra]) => ({
    id: slug(name),
    name,
    emoji,
    categoryId,
    ...(extra?.variant ? { variant: extra.variant } : {}),
    ...(extra?.restock ? { defaultRestockDays: extra.restock } : {}),
  })),
);

/** The list every new household starts with. */
export const DEFAULT_LIST = { name: "Groceries", iconSymbol: "cart", colorHex: "#8DB596", sortIndex: 0 };
