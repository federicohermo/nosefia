import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const dir = path.dirname(fileURLToPath(import.meta.url));
const datos = JSON.parse(fs.readFileSync(path.join(dir, "fixtures.json"), "utf-8"));

function diffDe(caso) {
  if (caso.diff_texto) return caso.diff_texto;
  const ruta = caso.diff_archivo;
  const inicio = caso.diff_inicio;
  const lineas = caso.src[ruta].split("\n").slice(inicio - 1);
  const cuerpo = lineas.map((ln) => `+${ln}`).join("\n");
  return `diff --git a/${ruta} b/${ruta}\n--- a/${ruta}\n+++ b/${ruta}\n@@ -${inicio},0 +${inicio},${lineas.length} @@\n${cuerpo}\n`;
}

export default function cargarCasos() {
  return datos.casos
    .filter((caso) => caso.eval_semantico)
    .map((caso) => {
      const contexto = Object.entries(caso.src)
        .map(([ruta, codigo]) => `# ${ruta}\n${codigo}`)
        .join("\n\n");
      return {
        description: caso.id,
        vars: { issue: caso.issue, diff: diffDe(caso), contexto },
        assert: [
          { type: "icontains", value: caso.eval_semantico.veredicto },
          { type: "llm-rubric", value: caso.eval_semantico.rubrica },
        ],
      };
    });
}
