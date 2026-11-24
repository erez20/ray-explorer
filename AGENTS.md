# Flutter Architecture Guidelines

Guidance for working in this codebase: a Flutter app following clean
architecture with a reactive, stream-based data flow. Stack: flutter_bloc
(cubits), get_it + injectable (DI), auto_route (navigation), rxdart
(subjects & stream composition), fimber (logging), plus dio (remote API)
and/or drift (SQLite) exactly as the stack table below dictates.

## Required Stack Packages

Projects adopting these conventions need these architectural dependencies.
`pubspec.yaml` is the source of truth for exact versions.

| Purpose | Packages |
|---|---|
| State and immutable value objects | `flutter_bloc`, `equatable` |
| Dependency injection | `get_it`, `injectable`, `injectable_generator` |
| Navigation | `auto_route`, `auto_route_generator` |
| Reactive stream composition | `rxdart` |
| Logging | `fimber` |
| Code generation | `build_runner` |
| Local SQLite persistence (only when the app persists locally) | `drift`, `drift_flutter`, `drift_dev` |
| Remote API access (only when the app calls a remote API) | `dio`, `json_annotation`, `json_serializable` |

The local-source (drift) and remote-source (dio) sections apply only when the
app actually has that concern. An app with a remote API requires the remote
stack; an app with local SQLite persistence requires the local stack. An app
with both concerns requires both stacks.

Keep this list aligned whenever this guide adds or removes an architectural
dependency. Feature-specific packages belong in `pubspec.yaml`, not here.

## Placeholder Definitions

When generating code, strict rules apply to the following placeholders:
- `<package_name>`: Must match the exact package name in `pubspec.yaml`.
- `<Aggregate>`: PascalCase for classes and types (e.g., `UserProfile`).
- `<aggregate>`: snake_case for file paths and snake_case properties (e.g., `user_profile`).
- `<camelAggregate>`: camelCase for variables and methods (e.g., `userProfile`).

## Directory Structure

```
lib/
├── main.dart            # Entry point → root app widget
├── main/                # TOP of the graph — imported by NO ONE. Composition root:
│                        #   injection wiring + config, root MaterialApp
├── core/                # BOTTOM — imported by everyone, imports nothing.
│   │                    #   Pure Dart (no Flutter). Cross-cutting, no business logic
│   ├── di/              # The getIt handle (di.dart)
│   ├── extensions/      # Pure-Dart extensions, one dir per extended type
│   │   └── int/         #   (*_ext.dart, e.g. duration_ext.dart)
│   └── logger/          # Logger initialization (app_logger.dart)
├── domain/              # Pure Dart business layer — NO Flutter imports
│   ├── entities/        # Equatable domain models
│   ├── repos/           # Abstract repository interfaces (implemented in data/)
│   ├── responses/       # DomainResponse<T> (Success/Failure/Loading) + sealed DomainError
│   └── use_cases/
│       ├── base/        # ExecUseCase<T, Params>, StreamUseCase<T, Params>
│       ├── <aggregate>/ # One directory per aggregate; one class per operation
│       │                #   (add, edit, delete, reorder…)
│       └── shared/      # Cross-aggregate operations
├── data/                # Implementation layer
│   ├── requests/        # Shared request contract + backend-specific requests
│   ├── sources/         # Source implementations grouped by origin:
│   │                    #   remote/<service>, local/<storage>, device/<capability>
│   └── repos/           # Repo implementations: wrap source calls in try/catch → Failure
└── ui/                  # Presentation layer
    ├── app/             # App-root cubit/state (e.g. restart)
    ├── theme/           # Design tokens — colors, fonts
    ├── constants/       # Layout constants (sizes, paddings)
    ├── type/            # Shared UI value types (enums, etc.)
    ├── routes/          # auto_route router (app_router.dart + generated .gr.dart)
    ├── screens/         # One directory per screen (see "Screen Structure" below)
    ├── dialogs/         # REUSABLE dialogs only, one dir per dialog (see "Dialogs")
    ├── ui_models/       # REUSABLE UI models only — a model scoped to one
    │                    #   screen lives under that screen (see "UI Models")
    └── widgets/         # REUSABLE widgets only, one dir per widget — anything
                         #   unique to one screen lives under that screen instead
```

**Dependency rule:** `ui → domain ← data`.
1. No imports from `domain` to `main`, `ui`, or `data`.
2. `ui` imports only from `ui`, `domain`, or `core`.
3. `data` imports only from `data`, `domain`, or `core`.

Generated files (`*.g.dart`, `*.gr.dart`, `*.config.dart`) are never edited by hand.

**The sandwich — `core` at the bottom, `main` at the top:**

- **`core/` is imported by everyone and imports nothing** in the app, so it must
  stay **pure Dart (no Flutter)** — `domain` may import it, and `domain` is
  Flutter-free. A helper that needs Flutter types is therefore not `core`: a
  pure-Dart extension goes in `core/extensions/`, a Flutter-typed one under
  `ui/`. The single exception: `core/` may import
  `package:flutter/foundation.dart` (compile-time constants, pure
  utilities) — nothing else from Flutter.
- **`main/` is imported by no one.** It is the composition root: it may import
  anything to wire the app together, but nothing depends on it. If a lower layer
  seems to need something from `main`, `main` injects it downward instead (see
  DI below).

## Dependency Injection (get_it + injectable)

DI is split to honor the sandwich. The **`getIt` handle** lives in
`core/di/di.dart` (`final getIt = GetIt.instance;` — pure, imported by every
provider). The **wiring** lives at the top in `main/injection/injection.dart`, because the
generated `injection.config.dart` imports nearly the whole app to register it.
Keep DI wiring and all DI modules together under `main/injection/`:

```text
main/injection/
├── injection.dart           # configureDependencies + @InjectableInit
├── injection.config.dart    # Generated registration; never edit by hand
└── module/                  # All @module declarations
    └── network_module.dart
```

Every DI module lives under `main/injection/module/`, one descriptive
`*_module.dart` file per module. The generated configuration stays beside
`injection.dart`. The shared `getIt` handle remains in `core/di/di.dart`, so
providers do not import the composition root. Bootstrap imports the wiring
from `main/injection/injection.dart`:


```dart
// core/di/di.dart — pure handle, imported everywhere
final getIt = GetIt.instance;

// main/injection/injection.dart — composition-root wiring, called by bootstrap
@InjectableInit(initializerName: 'init', preferRelativeImports: false, asExtension: true)
void configureDependencies() => getIt.init();
```

`main()` calls `configureDependencies()` before `runApp`. After adding or
changing any annotation, run
`dart run build_runner build --delete-conflicting-outputs`.

**Entrypoints & flavors.** `main/` owns `bootstrap.dart` plus one entrypoint
per flavor; the environment flows into `configureDependencies`. Dev-only
flags (mock API, screen jump) are neutralized outside debug builds inside
bootstrap.

**Logging setup.** Logging initialization lives in `core/logger/app_logger.dart`.
`initLogger()` plants `DebugTree()` (or environment-specific trees) and is
called in `main()` during bootstrap before `configureDependencies()`:

```dart
// core/logger/app_logger.dart — logger initialization
void initLogger() {
  if (kDebugMode) {
    Fimber.plantTree(DebugTree());
  }
  // Release logging trees are planted by the composition root, which owns
  // any external logging integration.
}
```

Use `Fimber` static methods (`Fimber.d`, `Fimber.i`, `Fimber.e`) directly across
cubits and services for log output.

Restart/reset is a `main/` concern too: `AppCubit` (in `ui/app/`) takes an
`onRestart` callback that `main.dart` supplies as
`() async { await getIt.reset(); configureDependencies(); }` — the cubit never
imports `main/`. App-root cubits (under `ui/app/`) omit provider and view files because they are instantiated and listened to directly at the composition root in `main.dart`.

**Optional full-app restart.** Add a root-restart wrapper only when an
operation—such as restoring a database—requires both rebuilding dependencies
and remounting the entire widget tree. Most apps do not need this pattern;
ordinary feature state changes should flow through cubits and streams instead.

When it is needed:

1. Bootstrap logging and dependencies before `runApp`, then place a
   `StatefulWidget` restart wrapper above the root app widget.
2. Let the wrapper own an incrementing key and provide a restart cubit/action
   with a callback that resets and reconfigures dependencies.
3. After that callback completes, emit a one-shot restart signal. A
   `BlocListener` in the wrapper increments the key in response.
4. Give the root app `ValueKey(key)`; changing it remounts the app against the
   newly configured dependencies.

Name the wrapper, action, and signal for the app at hand. A convenience
`restart(context)` helper is optional; prefer the restart cubit/action when it
is already available.

**Root app widget.** Keep the app shell in a dedicated widget under `main/`;
`main.dart` remains responsible only for bootstrap and composition. The root
widget owns the long-lived router instance and returns `MaterialApp.router`
from that router's configuration. Put app-wide configuration there—such as the
title, theme, localization, and navigation settings—and do not recreate the
router in `build`.

**What gets registered, and how:**

| Kind | Annotation | Lifetime |
|---|---|---|
| Database | `@singleton` | One instance, app lifetime |
| Repositories | `@LazySingleton(as: <DomainInterface>)` | One instance, created on first use |
| Repository-owned sources (remote, local, and device) | `@Injectable()` or `@Injectable(as: <SourceInterface>)` when abstracted | Factory — created for and retained by the owning repository |
| Use cases | `@injectable` | Factory — stateless and cheap, new instance per request |
| Coordinators | `@Injectable(as: <Interface>)` | Factory — fresh instance per screen/flow scope; lifecycle owned by the scoping `RepositoryProvider`, not by getIt |

Repositories register against their domain interfaces.
Repository-owned source interfaces live in `data/` and are required when real
and mock implementations must be interchangeable; otherwise a concrete source
may be registered with `@Injectable()`. An abstracted source implementation uses
`@Injectable(as: <SourceInterface>)`, and its repository injects that interface.

**Lifetime follows state ownership:** shared app infrastructure (database) and
repositories → singleton; repository-owned sources → factory + ownership by
the repository; scope-owned state (coordinators) → factory + the scope's
`dispose`; stateless use cases → factory. A factory source injected into a lazy
singleton repository is created with that repository and retained for its
lifetime; factory registration does not make that retained instance short-lived.

**Mocks & environments.** Impl selection uses injectable environments: real
repository-owned source impls `@Injectable(as: X, env: [Env.dev, Env.prod])`,
mocks `@Injectable(as: X, env: [Env.mock])`, living beside the real impl.
Device sources follow the same factory registration and repository ownership
rules as remote and local sources.
`configureDependencies(environment:)` selects the set; the bootstrap `mockApi`
flag maps to `Env.mock`. A class registered with no `env:` exists in every
environment. Choose environment restrictions per implementation; no feature
is implicitly always real. Mocks replace the *remote
source* for API aggregates and the *device source* for platform capabilities; repos are
never mocked, so repo logic runs under `Env.mock` too.

**Injectable constructors.** Never give an injectable class an optional
dependency parameter — injectable will fill it (see Gotchas). Test seams use
a `@visibleForTesting` named constructor.

**Config scalars.** Flavour/config values (base URL, API keys, app version)
reach lower layers as `@Named` primitives provided by a module under `main/injection/module/` —
lower layers never import the flavour enum.

**Async-initialised infra** (device ids, cached sessions) is built in
`bootstrap` and registered under its concrete type before
`configureDependencies`; a module under `main/injection/module/` exposes the interface over it —
never via `ignoreUnregisteredTypes` (see Gotchas).

**Interfaces are earned by consumers.** Only contracts consumed by `domain`
or `ui` get a domain interface; an abstraction used solely inside `data/`
(e.g. the token provider) stays in `data/` with no domain twin.

**Source ownership:** a repository-owned data source has exactly one owner —
its repo. No other class injects or resolves that source, including another
repository or a provider. The repository retains its injected instance; sources
are never shared between repositories.

Remote sources are stateless: each call executes one API operation and parses
its response. Their repositories own caching, refresh signals, retries,
sequencing, and polling when needed; do not add those mechanisms without a
requirement. Local sources own database access, row mapping, and database watch
streams; they may retain refresh subjects as described below.

**Source disposal:** a source that owns subjects, subscriptions, or other
closeable resources exposes `Future<void> dispose()` on its interface (or
concrete class when no interface is needed). Its owning repository awaits that
method from its own `@disposeMethod`-annotated `Future<void> dispose()`, along
with closing any resources the repository owns. Injectable registers the
repository's disposal callback; `await getIt.reset()` awaits cleanup. Factory
sources are not independently disposed by getIt. A source never closes shared
infrastructure such as `AppDatabase` or `Dio`; that infrastructure has its own
DI disposal lifecycle. Resource-free sources need no disposal method.

Device plugin wrappers are repository-owned sources with data-layer contracts;
they do not expose a second domain service interface. Cross-aggregate needs go through the other aggregate's
repo *interface*: preferably composed in a use case that injects both repos;
repo→repo injection is allowed for infrastructure cases but must stay acyclic.

**Never registered:** cubits, widgets, ui models. Cubits are constructed by hand
in providers, receiving deps through their constructors.

**Who may call `getIt`:** `main()` and `*_provider.dart` files only (see The
4-File Unit). Everything else — cubits, repos, sources, use cases — receives its
dependencies via constructor; injectable generates that wiring.

## Domain Layer

The domain layer is pure Dart. It knows nothing about Flutter, external APIs, databases, or UI. It defines the core business logic, entities, and the contracts (interfaces) for data retrieval.

```
domain/
├── entities/                   # Equatable domain models
│   └── <aggregate>_entity.dart
├── repos/                      # Abstract repository interfaces
│   └── <aggregate>_repo.dart
├── responses/                  # DomainResponse<T> (Success/Failure/Loading) + DomainError
│   ├── domain_response.dart
│   └── domain_error.dart
└── use_cases/                  # Business actions
    ├── base/                   # ExecUseCase<T, Params>, StreamUseCase<T, Params>
    └── <aggregate>/            # One directory per aggregate
        ├── <action>_<aggregate>_use_case.dart
        └── <aggregate>_stream_use_case.dart
```

### 1. Entities
Entities are immutable data classes representing the core business models.
- **Path:** `domain/entities/<aggregate>_entity.dart`
- **Rule:** Must extend `Equatable`. Must contain a `props` getter.
- **Rule:** No raw `Map<String, dynamic>` fields — a loose or unstable server
  payload stays a raw map only inside the remote model and reaches the domain
  as a typed (possibly all-nullable) value object, so wire keys are read in
  exactly one place.
- **Rule:** Wire enums are promoted to `domain/entities/` member-by-member,
  the moment one actually crosses the repo boundary (appears on an entity or
  a repo signature) — never as a whole family preemptively. A sibling that
  stays data-internal keeps a doc-comment pointer to its promoted relatives.
- **Rule:** Enums appearing on entities are domain vocabulary and live in
  `domain/entities/` (`api_enums.dart`); their JSON string mapping lives in
  remote models. Display-string extensions on domain enums live under `ui/`,
  never on the entity.
- **Rule:** A classification needed by both `data/` and `ui/` lives in
  `domain/`; the *route* half of any such mapping stays in `ui/routes/`.
- **Template:**
  ```dart
  import 'package:equatable/equatable.dart';

  class <Aggregate>Entity extends Equatable {
    final String id;
    final String title;

    const <Aggregate>Entity({
      required this.id,
      required this.title,
    });

    @override
    List<Object?> get props => [id, title];
  }
  ```

### 2. Repository Interfaces
Repository interfaces define the contract that the data layer must fulfill.
- **Path:** `domain/repos/<aggregate>_repo.dart`
- **Rule:** Pure abstract class. Synchronous actions must return `Future<DomainResponse<T>>` — never raw `Future<T>`. Streams must return `Stream<DomainResponse<T>>` or `Stream<T>`.
- **Rule:** Repo methods take entities or flat named params — never wire
  models and never a `Map`; request-body shapes are data-layer internals.
- **Template:**
  ```dart
  import 'package:<package_name>/domain/entities/<aggregate>_entity.dart';
  import 'package:<package_name>/domain/responses/domain_response.dart';

  abstract class <Aggregate>Repo {
    Future<DomainResponse<void>> update<Aggregate>({required <Aggregate>Entity item});
    Stream<DomainResponse<<Aggregate>Entity>> <aggregate>Stream({required String id});
  }
  ```

### 3. Use Cases
Use Cases encapsulate a single business action. They orchestrate repositories.
- **Rule:** Must be annotated with `@injectable`.
- **Rule:** Must extend `ExecUseCase<T, Params>` or `StreamUseCase<T, Params>`.
- **Rule:** Must define a dedicated `<Action><Aggregate>UseCaseParams` class.
  An operation with no arguments omits the Params class and uses the shared
  `NoParams` (in `use_cases/base/`) instead.
- **Rule:** Cubits access domain operations only through `ExecUseCase` or `StreamUseCase`; never inject repositories, platform services, data sources, or plugin classes into cubits. UI coordinators remain allowed for pure UI signals under the coordinator rules.
- **Rule:** Every repo method gets a use case in the aggregate's phase
  (eager) — no cubit should ever find a repo method unreachable.
- **Rule:** Use cases return domain *intent* (e.g. a next-step enum), never
  route names; mapping intent → route is UI-layer code in `ui/routes/`.
- **Rule:** When checking repository responses, use Dart 3 pattern matching (`if (resp case Failure(:final error))`).

**A. ExecUseCase (Future-based actions)**
- **Path:** `domain/use_cases/<aggregate>/<action>_<aggregate>_use_case.dart`
- **Template:**
  ```dart
  import 'package:<package_name>/domain/repos/<aggregate>_repo.dart';
  import 'package:<package_name>/domain/responses/domain_response.dart';
  import 'package:<package_name>/domain/use_cases/base/exec_use_case.dart';
  import 'package:injectable/injectable.dart';

  @injectable
  class <Action><Aggregate>UseCase extends ExecUseCase<void, <Action><Aggregate>UseCaseParams> {
    final <Aggregate>Repo repo;

    <Action><Aggregate>UseCase({required this.repo});

    @override
    Future<DomainResponse<void>> exec(<Action><Aggregate>UseCaseParams params) async {
      final resp = await repo.update<Aggregate>(item: params.item);

      // Dart 3 pattern matching for early return on failure
      if (resp case Failure(:final error)) {
        return Failure(error: error);
      }

      return const Success(null);
    }
  }

  class <Action><Aggregate>UseCaseParams {
    final <Aggregate>Entity item;

    <Action><Aggregate>UseCaseParams({required this.item});
  }
  ```

**B. StreamUseCase (Reactive streams)**
- **Path:** `domain/use_cases/<aggregate>/<aggregate>_stream_use_case.dart`
- **Template:**
  ```dart
  import 'package:<package_name>/domain/entities/<aggregate>_entity.dart';
  import 'package:<package_name>/domain/repos/<aggregate>_repo.dart';
  import 'package:<package_name>/domain/responses/domain_response.dart';
  import 'package:<package_name>/domain/use_cases/base/stream_use_case.dart';
  import 'package:injectable/injectable.dart';

  @injectable
  class <Aggregate>StreamUseCase extends StreamUseCase<DomainResponse<<Aggregate>Entity>, <Aggregate>StreamUseCaseParams> {
    final <Aggregate>Repo repo;

    <Aggregate>StreamUseCase({required this.repo});

    @override
    Stream<DomainResponse<<Aggregate>Entity>> stream(<Aggregate>StreamUseCaseParams params) {
      return repo.<aggregate>Stream(id: params.id);
    }
  }

  class <Aggregate>StreamUseCaseParams {
    final String id;

    <Aggregate>StreamUseCaseParams({required this.id});
  }
  ```

### 4. Domain Responses

`DomainResponse<T>` is a sealed 3-variant type: `Success(data)`,
`Failure(error)`, `Loading({data})` — Loading optionally carries the previous
value for stale-while-refreshing UI. All variants expose a nullable `data`
getter. `DomainError` is a sealed Equatable hierarchy (`NetworkError`,
`UnauthorizedError`, `ValidationError`, `UnknownError`, …) extended only when
an aggregate's error handling needs a new subtype.

**Error mapping.** `DomainError` gains a subtype the moment any consumer must
*distinguish* an outcome — including non-HTTP outcomes (a media asset rejected
by validation, a poll budget running out). Once a subtype exists, every repo
producing that outcome maps to it. A status or wire code that is meaningful on
only one endpoint (for example, a 409 representing an operation-specific conflict) is mapped
only for that repo method, and the scoping is proven by a negative test (the
same status elsewhere stays `NetworkError`). Repo-internal control-flow
exceptions never escape the repo; cubits never see wire codes, status numbers,
or message strings.

## Data Layer

```
data/
├── requests/                  # Executable operations, grouped by backend
│   ├── request.dart           # Request<T>: Future<T> exec()
│   ├── network/               # Dio bases and endpoint requests
│   │   ├── get_dio_request.dart
│   │   └── <operation>/      # One directory per concrete request operation
│   │       └── <operation>_request.dart
│   └── database/              # Only when database requests exist
│       └── db_request.dart    # Optional DbRequest<T> base
├── sources/                   # Implementations grouped by data origin
│   ├── remote/
│   │   └── <service>/         # API/service name
│   │       ├── <aggregate>_remote_source.dart
│   │       └── models/        # That service's wire-format models
│   │           └── <aggregate>_remote_model.dart
│   ├── local/
│   │   ├── database/          # Database definition, tables, migrations, sources
│   │   │   ├── database.dart
│   │   │   └── <aggregate>/
│   │   │       ├── <aggregate>_local_source.dart
│   │   │       └── <aggregate>_local_source_impl.dart
│   │   └── preferences/       # Preference-storage sources, when used
│   └── device/
│       ├── location/          # Location capability, not a GPS/plugin brand
│       └── motion/            # Gyroscope, accelerometer, etc., when used
└── repos/                      # Repository implementations
    └── <aggregate>_repo_impl.dart
```

### Source Placement

Group source implementations by **where the data comes from**, not by a
business aggregate at the root of `data/`:

- **Remote:** `data/sources/remote/<service>/`. Use the API or service name,
  not a physical server hostname. Several APIs may
  coexist, and one API may be hosted by several servers. Keep each service's
  wire-format models in its own `models/` folder, beside its source.
- **Local:** `data/sources/local/<storage>/`. Use `database/` for database
  definitions, tables, migrations and local database sources; use
  `preferences/` for preference storage. Add other storage folders only when
  used. A storage implementation detail such as a package name does not need
  to become the folder name.
- **Device:** `data/sources/device/<capability>/`. Prefer capabilities such
  as `location/`, `motion/`, `camera/` or `battery/` over hardware or plugin
  names. Location may combine GPS, Wi-Fi and other providers; motion may use
  several sensors. `device` is intentionally broader than `sensors`.
- Do not repeat `_source` in the grouping folders (`remote/`, not
  `remote_source/`). Source class/file names still use their descriptive
  source or service suffixes.
- Create only folders and abstractions the app actually needs. Add aggregate
  subfolders inside a service, storage or capability only when its size
  warrants them; do not create a top-level `data/<aggregate>/` source tree.
- Executable requests remain under `data/requests/<backend>/`; they are not
  moved into source folders. Remote models belong to the service whose wire
  format they represent, not in a global pool.

The tree above illustrates possible placements, not mandatory empty folders.
Create source origins only for capabilities required by the adopting app.

### 1. Remote Data Sources & API Requests

Every API call is split into three strictly enforced components: the Request, the Remote Model, and the Remote Source.

**A. Request Contract and Placement**

All executable data requests share the pure-Dart contract in
`data/requests/request.dart`:

```dart
abstract class Request<T> {
  Future<T> exec();
}
```

- `exec()` takes no arguments. Supply operation inputs and dependencies through
  named constructor parameters, so each instance describes one operation.
- Specify the concrete result type through `T`; do not use `dynamic` as the
  request contract. A raw JSON payload may still be `Map<String, dynamic>` or
  `List<dynamic>` before its source parses it into remote models.
- Group request bases and concrete requests by backend under `data/requests/`,
  not under aggregate directories or `data/network/`:
  - **Network:** `data/requests/network/`. Dio verb bases are
    `GetDioRequest<T>`, `PostDioRequest<T>`, etc., in `get_dio_request.dart`,
    `post_dio_request.dart`, etc. Each extends `Request<T>` and receives `Dio`
    through its constructor. Each endpoint request has its own operation
    directory: `data/requests/network/<operation>/<operation>_request.dart`,
    and extends the appropriate Dio verb. For example:
    `data/requests/network/search_items/search_items_request.dart`.
  - **Database:** `data/requests/database/`. If database requests exist, put
    `DbRequest<T>` in `db_request.dart` and each concrete database operation
    in `<operation>/<operation>_request.dart`. The base extends `Request<T>`
    and receives the database dependency.
    Database requests are constructed and executed only by local sources;
    repositories and use cases do not access them directly.
  - **Other backends:** use `data/requests/<backend>/` (for example `file/`),
    with each concrete request in `<operation>/<operation>_request.dart`
    and any justified backend-specific base directly in the backend folder.
    Bases extend `Request<T>`; a request with no useful backend base
    may extend `Request<T>` directly. Use descriptive backend-specific names.
- Create only the backends and bases the app actually uses. A shared execution
  contract does not require converting every source method into a request;
  database watch streams remain source APIs.
- Every concrete request gets an operation directory, even when it is the
  only request. Use snake_case for the operation, omitting the `_request`
  suffix from the directory name. Shared backend bases stay directly under
  `data/requests/<backend>/`. If aggregate grouping later becomes necessary,
  preserve the operation directory as
  `data/requests/<backend>/<aggregate>/<operation>/<operation>_request.dart`.
  Do not add the aggregate level early.
- Requests execute one operation and return backend results. Sources own
  parsing/mapping; repositories retain sequencing, retries, caching and domain
  error mapping. Never return `DomainResponse` from a request.
- When a request needs fixed operation-specific values (endpoint paths,
  query/body/header keys, fixed options), group them in a private
  `abstract final class _Const` in the same request file, with
  `static const` members. Dart does not support nested classes: put this
  companion class after the request class. Keep runtime values as request
  instance fields, and do not add an empty constants class when none is needed.
  For example, `SearchItemsRequest` uses `_Const.path = '/search/items'`
  and `_Const.queryKey = 'q'`.
- Exactly one network request class per API endpoint.

**Network request example:**
- **Template:**
  ```dart
  import 'package:<package_name>/data/requests/network/get_dio_request.dart';

  class Get<Aggregate>Request extends GetDioRequest<Map<String, dynamic>> {
    final String id;

    Get<Aggregate>Request({
      required this.id,
      required super.dio,
    });

    @override
    Future<Map<String, dynamic>> exec() async {
      final response = await dio.get<Object?>('${_Const.path}/$id');
      return response.data as Map<String, dynamic>;
    }
  }

  abstract final class _Const {
    static const path = '/<aggregate>';
  }
  ```

**B. The Remote Model**
- **Path:** `data/sources/remote/<service>/models/<aggregate>_remote_model.dart`
- **Rule:** Must be annotated with `@JsonSerializable()`. Must implement `fromJson`, `toJson`, and `toEntity()`.
- **Template:**
  ```dart
  import 'package:json_annotation/json_annotation.dart';
  import 'package:<package_name>/domain/entities/<aggregate>_entity.dart';

  part '<aggregate>_remote_model.g.dart';

  @JsonSerializable()
  class <Aggregate>RemoteModel {
    final String id;
    // ...fields

    <Aggregate>RemoteModel({required this.id});

    factory <Aggregate>RemoteModel.fromJson(Map<String, dynamic> json) => 
        _$<Aggregate>RemoteModelFromJson(json);
    
    Map<String, dynamic> toJson() => _$<Aggregate>RemoteModelToJson(this);

    <Aggregate>Entity toEntity() => <Aggregate>Entity(id: id);
  }
  ```

**C. The Remote Source**
- **Path:** `data/sources/remote/<service>/<aggregate>_remote_source.dart`
- **Rule:** Registered as an `@Injectable()` factory, owned exclusively by its repository. When real/mock implementations are interchangeable, define a data-layer source interface and register each implementation with `@Injectable(as: <Aggregate>RemoteSource, env: [...])`. Takes `Dio` via constructor. Instantiates the request, calls `exec()`, and returns the `RemoteModel`. Holds no cache, refresh subject, or subscription.
- **Template:**
  ```dart
  import 'package:dio/dio.dart';
  import 'package:injectable/injectable.dart';
  import 'package:<package_name>/data/requests/network/get_<aggregate>/get_<aggregate>_request.dart';
  import 'package:<package_name>/data/sources/remote/<service>/models/<aggregate>_remote_model.dart';

  @Injectable()
  class <Aggregate>RemoteSource {
    final Dio _dio;

    <Aggregate>RemoteSource({required Dio dio}) : _dio = dio;

    Future<<Aggregate>RemoteModel> get<Aggregate>({required String id}) async {
      final request = Get<Aggregate>Request(dio: _dio, id: id);
      final data = await request.exec();
      return <Aggregate>RemoteModel.fromJson(data);
    }
  }
  ```

### 2. Local Sources (Drift Persistence)

Local sources own access to `AppDatabase`. They may execute Drift directly or
construct database requests under `data/requests/database/` for individual
operations. Only local sources and their database requests touch the database;
repositories still access it exclusively through sources. No intermediate
models are needed: local sources map Drift rows directly to Domain Entities.

**A. The Interface**
- **Path:** `data/sources/local/database/<aggregate>/<aggregate>_local_source.dart`
- **Rule:** Pure abstract class defining CRUD and stream operations. Must include `Future<void> refresh();` and, when it owns closeable resources, `Future<void> dispose();`.

**B. The Implementation**
- **Path:** `data/sources/local/database/<aggregate>/<aggregate>_local_source_impl.dart`
- **Rule:** Registered as `@Injectable(as: <Aggregate>LocalSource)`, owned exclusively by its repository. Uses `BehaviorSubject` for manual refreshes. When generating Drift table access (e.g. `db.<aggregate>s`), properly pluralize the aggregate according to standard English rules (e.g., `Category` -> `Categories`, never `Categorys`).
- **Template:**
  ```dart
  import 'package:drift/drift.dart';
  import 'package:injectable/injectable.dart';
  import 'package:rxdart/rxdart.dart';
  import 'package:uuid/uuid.dart';
  import 'package:<package_name>/data/sources/local/database/database.dart';
  import 'package:<package_name>/domain/entities/<aggregate>_entity.dart';
  import 'package:<package_name>/data/sources/local/database/<aggregate>/<aggregate>_local_source.dart';

  @Injectable(as: <Aggregate>LocalSource)
  class <Aggregate>LocalSourceImpl implements <Aggregate>LocalSource {
    final AppDatabase db;
    final _refreshController = BehaviorSubject<void>();

    <Aggregate>LocalSourceImpl({required this.db});

    @override
    Future<void> refresh() async => _refreshController.add(null);

    @override
    Future<void> dispose() async {
      await _refreshController.close();
    }

    @override
    Future<<Aggregate>Entity> create<Aggregate>({required String title}) async {
      final companion = <Aggregate>sCompanion.insert(id: const Uuid().v4(), title: title);
      await db.into(db.<aggregate>s).insert(companion);
      return <Aggregate>Entity(id: companion.id.value, title: title); // Direct Entity mapping
    }

    @override
    Stream<List<<Aggregate>Entity>> <aggregate>sStream() {
      // Use switchMap to combine manual refresh with Drift's reactive watch()
      return _refreshController.startWith(null).switchMap((_) {
        return db.select(db.<aggregate>s).watch().map((rows) => 
          rows.map((row) => <Aggregate>Entity(id: row.id, title: row.title)).toList()
        );
      });
    }
  }
  ```

### 3. Repositories (Strict Error Boundaries & Data State)

Repositories orchestrate data but never touch the DB or API directly. They are the strict error boundary mapped to `DomainResponse<T>`.

The contract — paths, return types, parameter rules — is defined once in
"Repository Interfaces" (Domain Layer) above. The implementation rules:

- **Path:** Implementations sit in `data/repos/<aggregate>_repo_impl.dart`.
- **Rule:** Remote source calls execute one operation; sequencing, retries, and polling across
  calls belong to the repo (or a use case when they span aggregates).
- **Rule:** A single repository implementation may compose both local and remote sources. It exclusively owns and retains each source and disposes source-owned resources through its injectable disposal callback (see Source disposal).
  - For **local sources**, it often acts as a stateless passthrough (since Drift maintains the state), mapping database exceptions.
  - For **remote sources**, it may use stateful in-memory caching (e.g. `BehaviorSubject` + `Map`) to broadcast network results.
- **Published remote outcomes:** when a repository publishes `Loading` for a
  remote operation, it must update the cached response and publish the final
  `Success` or `Failure` for that same key, unless a newer read has superseded
  it under the rule below. Both expected and unexpected error branches publish
  the same response they return to the caller when still current; subscribers
  must not remain in `Loading` after the current operation fails. Test the
  published `Loading → Success` and `Loading → Failure` sequences and verify
  the current request's final published response matches its returned response.
- **Overlapping reads:** for reads that update shared repository state, the
  latest-started request for a cache key controls publication. Older requests
  still return their own domain response to their caller, but must not update
  the cache or publish either success or failure after being superseded. Use a
  per-key request identity and check it before committing the outcome; requests
  for different keys remain independent. A key includes every input that
  distinguishes the cached result. Remove completed request identities only if
  they still belong to that request. Test out-of-order completion, an older
  failure arriving after a newer success, an older success arriving after a
  newer failure, and independent keys. This policy applies to reads; writes
  require an explicit operation-specific concurrency policy.
- **Stream error boundary:** map both exceptions thrown while obtaining a source
  stream and errors emitted after subscription into emitted `Failure` values.
  Use an outer `try/catch` for stream creation and
  `StreamTransformer.fromHandlers` with `sink.add(Failure(...))` for error
  events. Returning a `Failure` from `Stream.handleError` does not emit it:
  that callback's return value is ignored. Do not close or cancel an otherwise
  open source stream after a recoverable error; later values must still map to
  `Success`. A source that closes after an error cannot recover without a new
  subscription; retries require an explicit policy, not an implicit loop.
  Test synchronous stream-creation failure, an emitted source error, and a
  subsequent source value producing `Success` after `Failure`.
- **Template:**
  ```dart
  import 'dart:async';

  import 'package:dio/dio.dart';
  import 'package:injectable/injectable.dart';
  import 'package:rxdart/rxdart.dart';
  import 'package:<package_name>/domain/entities/<aggregate>_entity.dart';
  import 'package:<package_name>/domain/repos/<aggregate>_repo.dart';
  import 'package:<package_name>/domain/responses/domain_response.dart';
  import 'package:<package_name>/domain/responses/domain_error.dart';
  import 'package:<package_name>/data/sources/local/database/<aggregate>/<aggregate>_local_source.dart';
  import 'package:<package_name>/data/sources/remote/<service>/<aggregate>_remote_source.dart';

  @LazySingleton(as: <Aggregate>Repo)
  class <Aggregate>RepoImpl implements <Aggregate>Repo {
    final <Aggregate>LocalSource localSource;
    final <Aggregate>RemoteSource remoteSource;
    
    // Stateful caching for remote data
    final _db = <String, DomainResponse<<Aggregate>Entity>>{};
    final _activeReads = <String, Object>{};
    final _subject = BehaviorSubject<Map<String, DomainResponse<<Aggregate>Entity>>>.seeded({});

    <Aggregate>RepoImpl({
      required this.localSource, 
      required this.remoteSource,
    });

    @disposeMethod
    Future<void> dispose() async {
      await localSource.dispose();
      await _subject.close();
    }

    // Example 1: Stateful Remote Interaction (Caching + Error Mapping)
    @override
    Future<DomainResponse<<Aggregate>Entity>> fetchRemote<Aggregate>({required String id}) async {
      final requestIdentity = Object();
      _activeReads[id] = requestIdentity;

      try {
        _db[id] = Loading(data: _db[id]?.data);
        _subject.add(Map.unmodifiable(_db));

        final model = await remoteSource.get<Aggregate>(id: id);
        final success = Success(model.toEntity());
        if (identical(_activeReads[id], requestIdentity)) {
          _db[id] = success;
          _subject.add(Map.unmodifiable(_db));
        }
        return success;
      } on DioException catch (e) {
        final failure = Failure<<Aggregate>Entity>(
          error: NetworkError(statusCode: e.response?.statusCode),
        );
        if (identical(_activeReads[id], requestIdentity)) {
          _db[id] = failure;
          _subject.add(Map.unmodifiable(_db));
        }
        return failure;
      } catch (e) {
        final failure = Failure<<Aggregate>Entity>(
          error: UnknownError(message: e.toString()),
        );
        if (identical(_activeReads[id], requestIdentity)) {
          _db[id] = failure;
          _subject.add(Map.unmodifiable(_db));
        }
        return failure;
      } finally {
        if (identical(_activeReads[id], requestIdentity)) {
          _activeReads.remove(id);
        }
      }
    }

    // Example 2: Stateless Local Interaction (DB Error Mapping)
    @override
    Future<DomainResponse<void>> updateLocal<Aggregate>({required <Aggregate>Entity item}) async {
      try {
        await localSource.update<Aggregate>(item: item);
        return const Success(null);
      } on Exception catch (e) {
        return Failure(error: DatabaseError(message: e.toString()));
      }
    }

    // Example 3: Stateless Local Stream (Stream Mapping)
    @override
    Stream<DomainResponse<<Aggregate>Entity>> <aggregate>Stream({required String id}) {
      try {
        return localSource.<aggregate>Stream(id: id).transform(
          StreamTransformer<
            <Aggregate>Entity,
            DomainResponse<<Aggregate>Entity>
          >.fromHandlers(
            handleData: (item, sink) {
              sink.add(Success(item));
            },
            handleError: (Object error, StackTrace stackTrace, sink) {
              sink.add(
                Failure(error: DatabaseError(message: error.toString())),
              );
            },
          ),
        );
      } catch (error) {
        return Stream<DomainResponse<<Aggregate>Entity>>.value(
          Failure(error: DatabaseError(message: error.toString())),
        );
      }
    }
  }
  ```

### 4. Device and Platform Sources

Platform operations that provide application data or implement business
behavior follow
`Cubit → ExecUseCase/StreamUseCase → Repository → DeviceSource → Plugin`.
The repository interface lives in `domain/repos/`; plugin-wrapper interfaces
and implementations live entirely in `data/`. Do not add a domain service
interface merely to wrap a plugin. A domain service is justified only by an
actual business rule that does not naturally belong to an entity or use case.

Presentation-only operations, including opening system settings, stay entirely
inside `ui/` and do not get domain use cases, repositories, or services.
UI code may invoke these presentation-only plugins directly or through a
UI-local adapter. Calling a platform API does not by itself make an operation
a domain concern.

Place device contracts and implementations together under
`data/sources/device/<capability>/`, named `<name>_source.dart` and
`<name>_source_impl.dart`. Only the owning repository injects the source.
Source interfaces are optional unless interchangeability is needed; any such
interface stays in `data/`. Source-specific exceptions also stay in `data/`.
Sources map plugin values to typed values, which may be domain entities;
repositories map source failures to domain errors and expose domain responses.
Use cases depend on repository interfaces, never on sources. Cubits map
resulting values to UI models and presentation state (for example, sensor
readings to visual offsets).

Device sources follow the existing source DI and disposal rules:
`@Injectable(as: <Name>Source)` when abstracted, or `@Injectable()` otherwise.
The singleton repository retains its source for its lifetime. Mocks replace
the source, using the same abstraction and environment selection as other
sources; repositories still run their real logic. A source that owns resources
is disposed by its repository. Initialize a resource only when required by the
capability; do not add empty lifecycle methods.

**Demand-driven sensors:** a long-lived repository or retained source does not
imply an always-running sensor. Start the underlying sensor subscription when
an active consumer subscribes; release it when the last consumer unsubscribes.
Share the underlying subscription when multiple consumers listen. The screen
cancels its use-case subscription when hidden, when the app enters the
background, and on cubit close, and resubscribes when visible and resumed.
The widget forwards route/app lifecycle changes to its cubit; the cubit owns
the use-case subscription. Cancellation must propagate through the use case,
repository, and source to the plugin.

A platform SDK calling a third-party HTTP endpoint belongs under
`data/sources/remote/<service>/`; reusable wire models stay in that service's
`models/` folder. SDK calls may remain inside the source implementation;
explicit HTTP request classes, when used, stay under `data/requests/network/`.
The request/model/source triad above applies to both authenticated and public
API sources.

Global UI effects — redirects like session expiry or forced upgrade, and
app-level banners — are domain signal streams exposed through stream use
cases backed by repositories; only the composition root listens and performs
the effect.

### 5. Network Infrastructure

`data/network/` holds the Dio instance factory and interceptors (auth token
refresh, headers, session/upgrade monitoring). Request classes do not live
here: the shared contract is `data/requests/request.dart`, and Dio verb bases
plus endpoint requests live under `data/requests/network/` (see Request
Contract and Placement). `createBareDio()` is the sanctioned interceptor-free
transport; its legitimate uses are token refresh and third-party/pre-signed
endpoints.

**Cross-aggregate reuse in `data/`.** Remote models, request classes and
wire-JSON helpers may be imported across aggregates; sources and repos may
not. When aggregates share a wire model, import it from the owning service's
`data/sources/remote/<service>/models/` folder. Service-specific wire formats
remain separate even when they describe the same domain entity.

## Screen & Flow Structure

A **screen** = has a route and a `Scaffold` (and usually a cubit). A **flow** =
several screens sharing one coordinator. Both live under `ui/screens/`:

```
ui/
└── screens/
    ├── <screen_name>/          # STANDALONE SCREEN
    │   ├── screen/             # <screen_name>_screen.dart (the Scaffold), plus the
    │   │                       #   rest of the 4-file unit if the screen has state
    │   ├── widgets/            # One directory per widget UNIQUE to this screen
    │   │   └── <widget_name>/  #   (a 4-file unit when it owns state)
    │   ├── dialogs/            # One directory per dialog UNIQUE to this screen —
    │   │   └── <name>_dialog/  #   sibling of widgets/ at every scope (see "Dialogs")
    │   ├── ui_models/          # UI models shared by this screen's widgets
    │   └── coordinator/        # <screen_name>_coordinator.dart + the
    │                           #   RepositoryProvider that scopes it. Create ONLY
    │                           #   if screen and widgets need coordination
    │                           #   (e.g. selection, totals, expand/collapse-all).
    └── <flow_name>/            # FLOW — create only when screens must share state
        ├── coordinator/        # <flow_name>_coordinator.dart — scoped above the
        │                       #   flow's nested router; injectable into every
        │                       #   cubit of every member screen
        ├── <screen_a>/         # Member screens: same shape as a standalone screen
        │   ├── screen/         #   (each may still have its own screen-local
        │   └── widgets/        #   coordinator for its own widgets)
        └── <screen_b>/
            ├── screen/
            └── widgets/
```

**Persona grouping.** Apps with multiple personas may add exactly one
grouping level: `ui/screens/{common,resident,pro}/<screen_name>/`. The
grouping level is namespace only — it owns no code of its own.

**Dev-only code.** Dev tooling (widget previews, debug menu) lives under
`ui/` like any screen; preview harness directories are dev-only and may be
excluded from architecture-test strictness only when unavoidable.

**Widget Variant Selectors.** When a UI component has multiple state-driven view variants (e.g. an app bar switching between a standard view and a selection view based on screen state), group the variants and their builder/selector widget together inside a single component directory (`widgets/<component_name>/`). The builder widget (e.g. `<Component>Builder`) owns the `BlocBuilder` switching logic and renders the appropriate variant.

A content-heavy variant widget may take the whole screen state
(`FeatureContent(state: state, ...)`) — it is screen-private, so the
coupling is already there. Smaller private pieces take explicit named params,
and reusable widgets under `ui/widgets/` always do (params in, callbacks
out — never a screen's state object).

### The 4-File Unit

A widget or screen that owns state has a cubit — and then always all four files,
named after it (`<name>_widget.dart` or `<name>_screen.dart`, `<name>_cubit.dart`, …):

| File | Role |
|---|---|
| `*_widget.dart` / `*_screen.dart` | View only — reads the cubit, renders, no logic (`*_screen.dart` for screens, `*_widget.dart` for widgets) |
| `*_cubit.dart` | Owns the logic; deps via constructor injection; subscribes to streams in `init()`, cancels in `close()` |
| `*_state.dart` | Equatable state with `copyWith` (explicit `clearX` flags for nullable fields) |
| `*_provider.dart` | The ONLY file that touches `getIt`. Fetches deps, `context.read`s scoped ones (e.g. the coordinator), creates the cubit in a `BlocProvider`, wraps the widget |

A cubit is never mandatory. If a widget has no state and no actions requiring a cubit, the other files don't exist: just `*_widget.dart` (or `<screen_name>_screen.dart`). Purely
view-mechanical state (`AnimationController`, `TextEditingController`, scroll
position) uses a `StatefulWidget`, not a cubit. A timer whose value feeds a
request payload or enforces a business limit is not view-mechanical — it
belongs in the cubit. Reusable helper widgets without
a 4-file unit use free descriptive naming without a required view suffix.

**Provider forms.** Most providers are a `StatelessWidget` returning a `BlocProvider`
that creates the cubit. However, when a provider receives data from a parent widget
that can change over the provider's lifecycle, implement the provider as a
`StatefulWidget` using `BlocProvider.value`: initialize the cubit in `initState()`,
dispose it in `dispose()`, and forward updated parent properties to the cubit inside
`didUpdateWidget()`.

**Root router.** Keep the root router in `ui/routes/` as a class extending
`RootStackRouter` and annotated with `@AutoRouterConfig`. It owns the root
`AutoRoute` list, including the initial route and default route type. The root
app widget supplies this router's configuration; it does not declare routes.

**Guards & deep links.** Route guards (auth/session) are auto_route guards
owned by the router; deep links and push-driven navigation flow from the
links/notifications stream use cases, backed by repositories and platform
sources, into the router at the composition root. Adopting auto_route in an existing named-route app is one atomic
cutover, not a per-screen migration.

**Route arguments** carry primitives or UI models — never entities or wire
models; flatten at the launcher rather than re-fetching by id.

**Dev tooling** may consume a derived path list the router exposes and push
by path, so a new route needs no second registration.

**Routing:** `@RoutePage()` goes on the outermost widget of each stack:

- **Screen:** the coordinator's provider if one exists → else the screen's
  provider → else the screen widget itself.
- **Flow:** the flow is a shell route — a `@RoutePage` widget where the flow
  coordinator's `RepositoryProvider` wraps a nested `AutoRouter()`; the member
  screens are its child routes.

### State

A cubit has exactly **one** state class — a single `Equatable` class, never a
sealed hierarchy of multiple states. It always has:

- `extends Equatable` with `props`.
- A `factory <Name>.init()` producing the initial state. Params are allowed when
  the initial state needs seed data (`FeatureState.init({required item})`);
  otherwise it takes none (`ScreenState.init()`).
- `copyWith`, with an explicit `clearX` bool flag for any field that needs to be
  set back to null (nullable fields can't be cleared through `x ?? this.x`).

The cubit changes state **only** through `emit(state.copyWith(...))` — never by
constructing a fresh state instance.

**One-time UI effects in normal cubits.** A cubit with renderable state keeps
its single Equatable state class and may add a nullable `effect` field for
snackbars, navigation, or dialog requests. Define an immutable Equatable effect
value in the narrowest consuming UI scope. It carries a semantic kind, any
required UI payload, and a unique occurrence ID from a cubit-owned incrementing
counter. Include the effect in state `props` and its ID in effect `props`, so
consecutive effects of the same kind remain distinguishable. Do not use the
clock to generate occurrence IDs. The effect carries no `BuildContext`,
callbacks, domain entities, or plugin objects.

A `BlocListener` handles only a non-null effect whose ID differs from the
previous state's effect ID. The widget performs the UI operation and calls
`acknowledgeEffect({required int effectId})`; the cubit clears it with
`emit(state.copyWith(clearEffect: true))` only if that ID is still current.
For asynchronous UI operations, acknowledge when the operation is launched,
before awaiting its completion, so a delayed acknowledgment cannot clear a
newer effect. An acknowledgment or unrelated state change never retriggers an
already handled effect. A single nullable effect is for one pending effect;
flows that must retain multiple pending effects need an explicit queue rather
than overwriting them. Test repeated identical effects, acknowledgment, and an
old acknowledgment arriving after a newer effect.

**Exception — one-shot signal cubits.** A cubit whose whole job is to emit a
transient signal rather than hold renderable state (e.g. an app-restart trigger)
uses a **sealed** state hierarchy instead: one variant per signal, plain classes
(no Equatable/copyWith/init). The widget reacts with a `BlocListener` that fires
on the signal variant. This is the *only* place a sealed multi-state hierarchy
is allowed; if the cubit holds anything a widget renders, it is not this case.

**Action-only cubits.** When a cubit exists solely to invoke use cases, emits
no UI effects or signals, and holds no renderable state, it still uses the
standard single `Equatable` state structure: an empty state class
(`props => []`), a parameterless `factory <Name>.init() => const <Name>()`, and a
no-op `copyWith()`.

**Time is a dependency.** A cubit that needs the current time takes
`DateTime Function() now` via its constructor (defaulted to `DateTime.now`).
Clock-derived values are computed once in the cubit and stored as state
data — state getters, UI models, and `fromEntity` factories never call
`DateTime.now()`. Genuine real-time infrastructure (e.g. token TTL) is
exempt, and each exemption is named explicitly in the architecture test.
Fixtures compared against the clock are defined relative to the injected
clock, never as absolute dates.

**No state-driven view branching in widgets.** A condition that *chooses
between* view variants is evaluated in the cubit or computed on the state/UI
model, and the widget renders via a variant selector (builder + one widget per
variant). Two things stay inline: a boolean *gate* that shows or hides a
single subtree (`if (state.hasError) ...[ErrorBanner()]`), and a reusable
widget styling itself from its own constructor parameters.

### Theme & Constants

- **Theme (`ui/theme/`):** Exposes design tokens (colors, palettes, font styles) through static utility classes (`AppColors`, `AppFonts`). Palette mapping and conversion utilities belong on `AppColors`.
- **Constants (`ui/constants/`):** Exposes layout constants (paddings, spacing) and dynamic layout helper methods accepting `BuildContext` (e.g. `Constants.itemDimension(context)`) through static utility classes (`Constants`).

### UI Models

The presentation counterpart of an entity: class named `<X>UI` (`ItemUI`,
`SelectedItemUI`), file named `<x>_ui.dart`. Name it after **what it presents,
not where it's used**: an aggregate's default presentation is plain
`<Aggregate>UI`; a prefix (`Selected…UI`, `New…FormUI`) is earned only by a
genuinely different projection.

**Placement — the narrowest scope that contains all consumers:**

1. Used by one widget → flat in that widget's directory (the unit's fifth file).
2. Used by several widgets of one screen (or screens of one flow) →
   `<screen_name>/ui_models/` (or `<flow_name>/ui_models/`).
3. Proven reuse across screens → top-level `ui/ui_models/`.

A model is promoted up the ladder only when a consumer from a wider scope
actually appears — never preemptively.

The same ladder applies to UI value types (enums, small plain classes): a
type consumed by one screen lives in that screen's directory (beside its
state or under its `ui_models/`); `ui/type/` is earned only by proven
cross-screen reuse.

- **Cubits and widgets deal only with UI models — never entities.** Entities
  appear inside a cubit only *in transit* at the domain boundary: map with
  `fromEntity` the moment a use case delivers one, and with `toEntity` right at
  the call when submitting back. State fields, widget code, and cubit public
  APIs never carry an entity.
- **Always `Equatable`, always `copyWith`** — same requirements as states.
- **`fromEntity` when an entity backs the model; `toEntity` only if some flow
  actually submits it back** to a use case. An input-only model the server
  never returns legitimately has only `toEntity`.
- **Widget config is not a UI model.** A class carrying callbacks has no `UI`
  suffix and no Equatable contract; it lives in the consuming widget's file.
- **Locale-dependent formatting** (dates, currency via
  `MaterialLocalizations`) happens in the widget; the UI model carries the
  raw value.
- **Pure value-object entities** (e.g. a geo point) may appear as widget
  parameters; aggregate entities may not.
- **UI models carry meaning, not paint.** When styling is state-derived, the
  model exposes a semantic variant (`ItemAccent.highlighted`), and the widget
  maps variant → theme values — a UI model never holds `Color`/`Gradient` or
  imports `ui/theme`.
- **Conversions get their own line.** Never bury `fromEntity`/`toEntity` inside
  another call's argument list — assign to a named local first, then pass it:

  ```dart
  // NO
  editItemUseCase.exec(uiModel.toEntity(existing: state.uiModel));
  // YES
  final entity = uiModel.toEntity(existing: state.uiModel);
  editItemUseCase.exec(entity);
  ```

### Widget Communication Rules

**Prime rule: a cubit is never aware of another cubit** — no references, no
subscriptions, in any direction. A cross-cubit effect travels on exactly one of
two channels, chosen by the nature of the change:

- **It changes data (db / server)?** Then it isn't communication at all — call
  the use case. Affected cubits react through the domain streams they already
  subscribe to (perform an action → db write → every watching stream re-emits).
  A data change is **never** echoed through the coordinator.
- **It is pure UI** (selection, expand/collapse, gesture signals)? → the
  coordinator.

For widgets under `screens/<screen_name>/widgets/`:

1. **Internal state affecting no one else → own cubit.**
2. **Affects a sibling's UI state (sibling has its own cubit) → coordinator.**
   A *sibling* is any other cubit under the same coordinator's scope — in the
   same screen, or in a sister screen of the flow. Also the only channel that
   physically works: cubits cannot subscribe to each other — the coordinator is
   injectable into any cubit.
3. **Affects only the father (the screen), or a sibling relying on the father's
   state → father's state.** Call `context.read<ScreenCubit>().method()` to
   affect it; watch it with `BlocBuilder` to read it.
4. **No callbacks** — the screen cubit is already the channel (rule 3).

**Precedence (rules 2 vs 3):** if any sibling cubit needs the signal, the
coordinator wins; the screen cubit subscribes to the coordinator like any other
consumer. Father state only when no sibling cubit is involved.

**Reusable widgets** (`ui/widgets/`) are the opposite regime: params in,
callbacks out, nothing else. Never `context.read` a feature's cubit, never touch
a coordinator — or the widget is no longer reusable.

### Dialogs

A **dialog** is anything presented on its own modal route — `showDialog` or
`showModalBottomSheet`; which one is an implementation detail hidden inside the
dialog's `show()`. The `_dialog` suffix is a view-role suffix parallel to
`_widget`: the view file is `<name>_dialog.dart` (class `<Name>Dialog`), and a
dialog that owns state completes the 4-file unit (`<name>_dialog_cubit.dart`,
`..._state.dart`, `..._provider.dart`).

**Placement** mirrors widgets — `dialogs/` is a sibling of `widgets/` at every
scope: `<screen_name>/dialogs/` for screen dialogs (create only when needed),
`ui/dialogs/` for reusable ones. The scope ladder applies unchanged.

**Widgets specific to a dialog:** dialogs never nest a `widgets/` of their own —
they are leaf units, like widgets. Small dialog-internal pieces are private
classes in the dialog's own file; anything that earns its own unit goes in the
screen's `widgets/` (also the natural home for a widget shared by several
dialogs, e.g. a color picker used by two forms). Inside a dialog's subtree the
communication rules apply with the dialog's cubit as the father. Dialog
*chrome* — a shell widget a dialog composes (no route, no `show()`) — is a
plain reusable widget under `ui/widgets/`, not a dialog.

**The route boundary.** A dialog's route is a *sibling* of the screen's route,
not a child — the screen's providers are unreachable from inside it, so the
widget communication rules do not cross it. Instead:

- **In: params** — a snapshot taken by the launcher (`uiModel: state.uiModel`).
- **Out:** a callback for flow dialogs (forms:
  `onUpdate: cubit.editItem`), or an awaited result for decision dialogs
  (`final ok = await ConfirmDialog.show(...); if (ok) cubit.deleteItem();` —
  the launcher applies the domain meaning).
- **Never bridge with `BlocProvider.value`** to observe a screen cubit from a
  dialog. A dialog that needs *live* data gets its own cubit subscribing to a
  domain stream, keyed by ids passed as params — same logic as rule 2: a cubit
  that needs live data goes to the domain, never to another cubit. The one
  exception: live *device/session* state owned by the parent cubit with no
  domain stream (e.g. a recorder's elapsed seconds) may be observed via
  `BlocProvider.value`.
- **Device/platform operations that provide application data or implement
  business behavior:** a stateful dialog receives the relevant use
  cases through its own provider and invokes them through its cubit. A
  stateless decision dialog returns a result for the launching widget to pass
  to its cubit. Never pass a data source or its plugin into a dialog, resolve
  one in its provider, or expose one on a screen cubit for the dialog to call.
  Presentation-only platform operations stay in `ui/` and follow the UI-local
  rule under Device and Platform Sources.

**Opening.** Every dialog exposes a
`static Future<T?> show(BuildContext context, {...})` that owns the route
plumbing; launchers never call `showDialog`/`showModalBottomSheet` directly.
Opening is a **widget's** job:

- User-triggered: call `<Name>Dialog.show(...)` in the tap handler.
- Cubit-triggered: a normal cubit sets its one-time UI effect field; a
  dedicated signal-only cubit may use the State exception. A `BlocListener`
  in the widget opens the dialog and acknowledges normal-state effects under
  the State rules. **A cubit never touches
  `BuildContext`** — no navigation, dialogs, sheets, or snackbars from cubits.

Guard with `context.mounted` before using a context after any `await`.

### Coordinator Anatomy

The coordinator coordinates through rx: it is a plain class (abstract interface
+ `Impl`, registered `@Injectable(as: ...)`) holding **one `BehaviorSubject` per
  signal**, with void methods as the write side and streams as the read side:

```dart
abstract class <Name>Coordinator {
  Stream<Item?> get listenToItemSelected;        // read: raw stream
  Stream<bool> listenIsItemSelected({required String id});  // read: filtered per consumer
  void itemSelected({required Item item});                  // write
  void clearItemSelection();                     // write
  void dispose();
}

@Injectable(as: <Name>Coordinator)
class <Name>CoordinatorImpl implements <Name>Coordinator {
  final _itemSelected = BehaviorSubject<Item?>();
  final _total = BehaviorSubject<int>.seeded(0); // seeded: has a value pre-write

  @override
  Stream<Item?> get listenToItemSelected => _itemSelected.stream;

  @override
  Stream<bool> listenIsItemSelected({required String id}) =>
      _itemSelected.stream.map((e) => e?.id == id);

  @override
  void itemSelected({required Item item}) => _itemSelected.add(item);

  @override
  void clearItemSelection() => _itemSelected.add(null);

  @override
  void dispose() {
    _itemSelected.close();
    _total.close();
  }
}
```

The rules that make it work:

- **`BehaviorSubject`, not `StreamController`** — it replays the latest value,
  so a cubit created after a signal fired still syncs on subscribe. Use
  `.seeded(...)` when consumers need a value before the first write.
- **Writers call methods, readers get streams.** No one outside the impl ever
  sees a subject. Expose raw streams (`listenToX`) or per-consumer slices
  (`listenIsItemSelected(id: id)` via `.map`/`.where`) so each subscriber receives
  only what concerns it.
- **No logic, no storage, UI signals only.** The coordinator is **deaf to the
  domain**: it never calls *or listens to* a use case, holds no renderable
  state, and never carries data-change echoes — live data always travels
  through domain streams straight to the cubits that need it (see the prime
  rule). A coordinator that subscribed to the domain would just be a cubit
  rebuilt badly out of raw subjects. Each consuming cubit subscribes in
  `init()`, mirrors what it needs into its own state with `emit`, and cancels
  the subscription in `close()`.
- **Lifecycle.** `dispose()` closes every subject, and the `RepositoryProvider`
  that scopes the coordinator owns that call
  (`dispose: (c) => c.dispose()`) — the subjects die with the scope.
- **Naming.** Streams are `listenToX` / `listenIsX(param)`; write methods are
  imperative verbs (`itemSelected`, `clearItemSelection`, `updateTotal`).

## Code Style

- **Imports:** full package path (`package:<app>/...`) for anything outside the
  file's own directory; bare filename (`import 'item_state.dart';`) for files
  in the same directory; `../` never. Package paths keep consumers greppable
  and rewritable when files move; bare same-dir imports keep a unit's internal
  wiring intact when its whole directory moves. No lint expresses this hybrid —
  `avoid_relative_lib_imports` guards the worst case, the rest is convention.
- **Named parameters, always:** constructors and functions take named
  parameters (`{required this.xxx}`), never positional — including
  single-argument methods (`deleteItem({required itemId})`,
  `selectItem({required itemId})`). Since named parameters cannot be
  private, injected dependency fields are public (`final ItemRepo itemRepo`,
  not `_repo`). This rule applies to declarations we control, not calls to
  third-party APIs. The only app-defined positional exceptions are
  `Success(data)`, `fromEntity(entity)`, `fromJson(json)` (the serialization
  factory convention), `exec(params)`, and `stream(params)`. Both use-case
  entrypoints take their dedicated Params object positionally; fields within
  that object use named constructor parameters. `toEntity()` takes no arguments
  when none are needed; any contextual arguments are named, for example
  `toEntity(existing: existingEntity)`. Overrides and callbacks whose signatures
  are fixed by Dart, Flutter, or a package retain the required signature (for
  example, `build(BuildContext context)` and `map((event) => ...)`). These
  exceptions do not permit positional parameters on other app-defined APIs.
- **Naming:** intention-revealing, pronounceable, searchable. Classes are
  nouns, methods are verbs. Grab-bag words are banned: no `Manager`,
  `Helper`, `Util`, `data`, `info` — name the responsibility instead.
- **Comments:** code should explain itself; a comment states only what the
  code cannot (a constraint, a warning, a wire quirk). Never commit
  commented-out code — delete it, git remembers.
- **Functions do one thing** at one level of abstraction, with no hidden
  side effects. Dispatching *is* one thing: `if (cond) funcA() else funcB()`
  — or a builder choosing between named widgets (see Widget Variant
  Selectors) — is the preferred shape for branching. Extract the branch
  *bodies* into named functions/widgets; never replace a simple branch with
  a class hierarchy.
- **Composition over inheritance.** The only sanctioned base classes are the
  framework seams this guide defines: `ExecUseCase`/`StreamUseCase`, the
  `Request<T>` and its backend bases (`GetDioRequest<T>`, `PostDioRequest<T>`,
  `DbRequest<T>` when used, …), and the sealed
  `DomainResponse`/`DomainError` hierarchies. Never introduce a
  `BaseCubit`/`BaseScreen`/`BaseWidget` — shared behavior travels by
  composition (a wrapper widget like `BaseAppScreen` that screens *nest*,
  a helper class cubits *inject*), never by extension.

## Testing Notes

- After a route push, always `pumpAndSettle()` — a fixed-duration `pump`
  races the router's transition.
- Arrange-Act-Assert structure; one behavior per test; the test name states
  the behavior (`'UpdateItemUseCase forwards the item id'`), not the
  method under test. Test code is held to production-code standards.

## Architecture Tests

Every project includes an automated architecture test that parses all `.dart`
files and enforces the rules mechanically — prose is guidance, the test is
law. **The file itself is the source of truth: `test/architecture_test.dart`.**

**Runner compatibility.** Architecture tests must be pure Dart so they run
both from Android Studio's Dart run/test configurations and within the full
Flutter test suite:

- Import `package:test/test.dart`, never `package:flutter_test/flutter_test.dart`.
- Declare `test` explicitly under `dev_dependencies` in `pubspec.yaml`; do not
  rely on a transitive dependency. Resolve a version compatible with the
  project's Flutter SDK and its pinned `test_api`.
- Use Dart file APIs and `package:analyzer` for source inspection. Do not
  import Flutter libraries or app code that transitively needs `dart:ui`.
- Before marking a new or changed architecture test complete, verify both
  `dart test/architecture_test.dart` (the IDE's command-line launch) and
  `flutter test` (the complete suite), using the project's configured SDK.
- Keep widget tests on `package:flutter_test/flutter_test.dart`; run them
  through Flutter Test configurations or `flutter test`.

A plain-Dart launch of a Flutter-dependent test can fail inside the compiler
with `InvalidType` / `FunctionType` in the FFI transformer. Keep architecture
tests independent of Flutter rather than relying on a different IDE runner.

The architecture test must cover:

- The layer boundaries: `domain` imports no `main`/`ui`/`data`; `ui` imports
  only `ui`/`domain`/`core`; `data` imports only `data`/`domain`/`core`;
  `core` imports only `core`.
- `lib/` holds exactly the sanctioned roots (`main.dart` plus
  `main/core/domain/data/ui` and any explicitly listed dev-only roots).
- No public member of a `*_cubit.dart` carries an Entity type.
- No `DateTime.now()` outside `main/` and cubits; each genuine exemption is
  named explicitly in the test.
- Every dialog under `ui/dialogs/` has at least two consuming screens.

When a prose rule in this document becomes mechanically checkable, it gains a
check in that file — extend the test, don't restate the code here.

## Gotchas (reference)

Incidents that produced rules above — kept for the *why*, read on demand:

- **Optional dependency on an injectable class:** injectable fills optional
  parameters like required ones. An optional `Dio?` test seam once silently
  routed the app's authenticated dio to a third-party API. Hence: no optional
  deps on injectables; test seams are `@visibleForTesting` named constructors.
- **`ignoreUnregisteredTypes` stack overflow:** passing a type that other
  registrations depend on to `ignoreUnregisteredTypes` makes
  injectable_generator's dependency sort stack-overflow with no useful error.
  Hence: async-initialised infra is registered under its concrete type in
  bootstrap before `configureDependencies` runs.
