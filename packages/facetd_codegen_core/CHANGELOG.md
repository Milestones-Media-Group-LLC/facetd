## 0.4.0 - 2026-12-25

## 0.4.1

- Publish pub.dev pana readiness improvements (formatting, Dartdoc coverage, and `build` compatibility range).

### Code Refactoring

 - **codegen**: extract shared codegen infrastructure into facetd_codegen_core. ([5437fb00](https://github.com/Milestones-Media-Group-LLC/facetd/commit/5437fb004bf605000abdc53c3fc2fddf435b1d1d))

## 0.2.0

- Initial release of `facetd_codegen_core`: target-agnostic codegen models (`FacetdRouteSpec`, `FacetdParamSpec`, `FacetdModuleModel`, `HostProgram`, `HostMount`), readers (`readFacetdModule`, `readFacetdTargetModule`, `decodeHostProgram`), descriptor emitter/generator (`FacetdDescriptorEmitter`, `MicroDescriptorGenerator`), shared federation helpers, shared module generator base (`FacetdModuleGeneratorBase`), and parameterized host composition emitter (`emitTargetHostLibrary`).
