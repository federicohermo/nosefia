# No se fía

Un empleado nuevo hace su primer turno nocturno en un almacén. Atiende por la ventanilla,
cumple las tareas que le dejó el jefe y, con el correr de los días, empieza a notar que algo no
cierra. Cada minuto que dedica a averiguar qué pasa es un minuto que no dedica a su trabajo.

Proyecto de la cátedra de Videojuegos (FADU) — **equipo Manada**. Godot 4.7, GDScript.

## Empezar

```bash
pip install "gdtoolkit==4.8.*"                              # el linter de GDScript
python .github/scripts/descargar_godot_nativo.py descargar  # el motor corregido del proyecto
python .claude/scripts/verificar.py                         # correr todo
```

El paso a paso —incluidas las dos trampas de Windows que cuestan una tarde cada una— está en
[docs/guides/quickstart.md](./docs/guides/quickstart.md).

Abrí `project.godot` con el motor corregido para trabajar en el juego. gdUnit4 viene con el repo:
no hay nada que instalar.

## Cómo se trabaja acá

- **El contrato manda.** Lo que el juego tiene que hacer vive en `specs/`, una capacidad por
  archivo. El plan de un cambio es un issue de GitHub. El prefijo de la rama dice qué clase de
  cambio es: lo verifica un hook, no la buena voluntad.
- **El test funcional va primero.** Las pruebas cubren flujos observables y rendimiento, sin
  espejos 1:1 ni tests de UI; `gate_de_tests.py` valida esa higiene.
- **`staging` integra, `main` es lo que se entrega.** Cada cambio entra por su rama y su PR.
- **`python .claude/scripts/verificar.py` antes de cada PR.** Es lo mismo que corre la CI.

El detalle está en [CLAUDE.md](./CLAUDE.md) —que es también la guía para los agentes— y en
[docs/](./docs/).

## Dónde está cada cosa

| Qué | Dónde |
|---|---|
| Diseño: pitch, core loop, sistemas, alcance | el **GDD** en Notion (documento vivo) |
| Tareas, sprints y backlog | **Notion** |
| Referencias estéticas | **Figma** · **Miro** |
| Referencias de audio | **Drive** |
| El plan de cada entrega | [GitHub Issues](https://github.com/federicohermo/nosefia/issues) |
| Documentación técnica | [docs/](./docs/) |

## El equipo

Camila Dos Santos · Federico Hermo · Martín Páez Gerez · Tiago Picolo · Mía Sanz Pedemonte
