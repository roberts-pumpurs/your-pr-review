# HTML report

One self-contained HTML file. Tailwind and Mermaid come from their CDNs, and there is no other script.

```html
<!doctype html>
<html lang="en">
  <head>
    <meta charset="utf-8" />
    <title>Architecture review: REPOSITORY</title>
    <script src="https://cdn.tailwindcss.com"></script>
    <script type="module">
      import mermaid from "https://cdn.jsdelivr.net/npm/mermaid@11/dist/mermaid.esm.min.mjs";
      mermaid.initialize({ startOnLoad: true, theme: "neutral" });
    </script>
    <style>
      .seam { stroke-dasharray: 4 4; }
      .leak { stroke: #dc2626; }
      .deep { background: linear-gradient(135deg, #0f172a, #1e293b); }
    </style>
  </head>
  <body class="bg-stone-50 text-slate-900 font-sans">
    <main class="max-w-5xl mx-auto px-6 py-12 space-y-12">
      <header><!-- repository, commit, date, legend --></header>
      <section id="candidates" class="space-y-10"></section>
      <section id="top-recommendation"></section>
    </main>
  </body>
</html>
```

The legend: a solid box is a module, a dashed line a seam, a red arrow a leak, a thick dark box a deep module. Go
straight from the legend to the candidates.

## Card

One `<article>` per candidate:

- a short title that names the deepening, such as "One module for order intake";
- badges: the strength (`Strong` emerald, `Worth exploring` amber, `Speculative` slate) and the kind of dependency;
- the files, in monospace;
- **before and after**, side by side, each about 320px tall. The drawings carry the argument: when one needs a paragraph
  to explain it, draw it again;
- one sentence for the problem, one for the solution, and the benefits as bullets of at most six words;
- an amber line when the candidate goes against a decision record.

## Drawings

Pick the one that shows the point:

- **Graph.** A Mermaid `flowchart` for who calls whom, with leaks in red. A sequence diagram for round trips.
- **Cross-section.** Stacked bands for the modules one call passes through: many thin ones before, one thick one after.
- **Mass.** Two rectangles per module, interface and implementation. A shallow module's are nearly equal.
- **Collapse.** A tree of calls as nested boxes before, and one box with the calls faded inside it after.

Use boxes made of `<div>`s with inline SVG arrows when Mermaid's layout hides the point.

Every box, label and path names something that exists. Check each with a search before you draw it.
