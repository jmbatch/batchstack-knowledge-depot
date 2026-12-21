# My First React Project (Next.js): Step by Step

Scaffold a Next.js app with Tailwind CSS and shadcn/ui, then render the example
[AnsibleToolMap.jsx](AnsibleToolMap.jsx) component on the home page.

## Prerequisites

- Node.js **LTS (20 or newer)**: `node -v`. On Linux/WSL, [nvm](https://github.com/nvm-sh/nvm) makes this easy: `nvm install --lts`.
- A terminal in a folder you don't mind using.

## Step 1: Scaffold the app (Tailwind included)

```bash
npx create-next-app@latest ansible-map
```

Answer the prompts (wording varies slightly between versions):

```text
✔ TypeScript?              → No
✔ ESLint?                  → Yes
✔ Tailwind CSS?            → Yes   (sets up Tailwind v4 for you)
✔ src/ directory?          → Yes
✔ App Router?              → Yes
✔ Customize import alias?  → No    (keeps the default @/*)
```

```bash
cd ansible-map
```

> Older guides run `npx tailwindcss init -p` and add `@tailwind base;` lines. That's Tailwind **v3**.
> Tailwind v4 (what create-next-app installs now) has no `init` command and no `tailwind.config.js`
> by default; `src/app/globals.css` simply contains `@import "tailwindcss";`.

## Step 2: Install UI dependencies

```bash
npm install lucide-react
npx shadcn@latest init            # accept the defaults
npx shadcn@latest add card badge  # the components AnsibleToolMap uses
```

This creates `src/components/ui/card.jsx` and `badge.jsx`.

If the `@/*` alias doesn't resolve, check `jsconfig.json` at the project root:

```json
{
  "compilerOptions": {
    "paths": { "@/*": ["./src/*"] }
  }
}
```

## Step 3: Add the component

Copy [AnsibleToolMap.jsx](AnsibleToolMap.jsx) from this repo to `src/components/AnsibleToolMap.jsx`.
It imports from `@/components/ui/...` and `lucide-react`, both installed above.

## Step 4: Render it on the home page

Replace `src/app/page.js` with:

```jsx
import AnsibleToolMap from "@/components/AnsibleToolMap";

export default function Page() {
  return (
    <main className="min-h-screen p-6 bg-white">
      <AnsibleToolMap />
    </main>
  );
}
```

> `AnsibleToolMap.jsx` starts with `"use client";` because it uses a React hook (`useMemo`).
> In the App Router, components are Server Components unless marked that way.

## Step 5: Run it

```bash
npm run dev
```

Open <http://localhost:3000>.

## Next steps

- `npm run build && npm start` to try a production build.
- `npm run lint` to check the code.
