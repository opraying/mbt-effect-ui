// Single source of truth mapping Effect v4 (`effect@4.1.5` + all 24 `@effect/*@4.1.5`
// packages) modules & services into the 61 MoonBit packages of `opraying/effect`.

// 1. All 24 official @effect/* packages -> MoonBit subpackages
export const AT_EFFECT_PACKAGES = {
  "@effect/platform-node": { pkg: "PlatformNode", sharedDeps: ["@effect/platform-node-shared"] },
  "@effect/platform-bun": { pkg: "PlatformBun", sharedDeps: ["@effect/platform-node-shared"] },
  "@effect/platform-browser": { pkg: "PlatformBrowser" },
  "@effect/opentelemetry": { pkg: "OpenTelemetry" },
  "@effect/sql-pg": { pkg: "SqlPg" },
  "@effect/sql-mysql2": { pkg: "SqlMysql2" },
  "@effect/sql-mssql": { pkg: "SqlMssql" },
  "@effect/sql-clickhouse": { pkg: "SqlClickhouse" },
  "@effect/sql-libsql": { pkg: "SqlLibsql" },
  "@effect/sql-d1": { pkg: "SqlD1" },
  "@effect/sql-sqlite-node": { pkg: "SqlSqliteNode" },
  "@effect/sql-sqlite-bun": { pkg: "SqlSqliteBun" },
  "@effect/sql-sqlite-wasm": { pkg: "SqlSqliteWasm" },
  "@effect/sql-sqlite-do": { pkg: "SqlSqliteDo" },
  "@effect/sql-sqlite-react-native": { pkg: "SqlSqliteRn" },
  "@effect/ai-openai": { pkg: "AiOpenai" },
  "@effect/ai-openai-compat": { pkg: "AiOpenaiCompat" },
  "@effect/ai-anthropic": { pkg: "AiAnthropic" },
  "@effect/ai-openrouter": { pkg: "AiOpenrouter" },
  "@effect/ai-amazon-bedrock": { pkg: "AiBedrock" },
  "@effect/vitest": { pkg: "Vitest" },
  "@effect/atom-react": { pkg: "AtomReact" },
  "@effect/atom-solid": { pkg: "AtomSolid" },
  "@effect/atom-vue": { pkg: "AtomVue" },
}

// Transitive shared package under node_modules/@effect whose modules are re-exported by Bun/Node
export const EXTRA_AT_EFFECT_SCOPES = {
  "@effect/platform-node-shared": { pkg: "PlatformNode" },
}

// 2. Unified map of ALL 323 bound `effect/*` modules -> MoonBit package + metadata
export const EFFECT_MODULE_MAP = {
  // Core Effect, Layer, Scope, Fiber, Exit, Cause, Context, Runtime, Duration
  "effect/Effect": { pkg: "Effect", extraPkgs: ["Async", "Observe", "Schedule"], mbtTypes: ["Effect", "Gen"] },
  "effect/Layer": { pkg: "Effect", mbtTypes: ["Layer"] },
  "effect/Scope": { pkg: "Effect", mbtTypes: ["Scope"] },
  "effect/Fiber": { pkg: "Effect", mbtTypes: ["Fiber"] },
  "effect/Exit": { pkg: "Effect", mbtTypes: ["Exit"] },
  "effect/Cause": { pkg: "Effect", mbtTypes: ["Cause", "Defect"] },
  "effect/Context": { pkg: "Effect", mbtTypes: [] },
  "effect/ManagedRuntime": { pkg: "Effect", extraPkgs: ["Async"], mbtTypes: ["ManagedRuntime"] },
  "effect/Runtime": { pkg: "Effect", mbtTypes: ["Runtime"] },
  "effect/Duration": { pkg: "Effect", extraPkgs: ["Schedule"], mbtTypes: ["Duration"] },
  "effect/ExecutionPlan": { pkg: "Effect", mbtTypes: ["ExecutionPlan"] },
  "effect/FiberHandle": { pkg: "Effect", mbtTypes: ["FiberHandle"] },
  "effect/LayerMap": { pkg: "Effect", mbtTypes: ["LayerMap"] },
  "effect/LayerRef": { pkg: "Effect", mbtTypes: ["LayerRef"] },
  "effect/RcMap": { pkg: "Effect", mbtTypes: ["RcMap"] },
  "effect/RcRef": { pkg: "Effect", mbtTypes: ["RcRef"] },
  "effect/Request": { pkg: "Effect", mbtTypes: ["Request"] },
  "effect/RequestResolver": { pkg: "Effect", mbtTypes: ["RequestResolver"] },
  "effect/Resource": { pkg: "Effect", mbtTypes: ["Resource"] },
  "effect/ScopedRef": { pkg: "Effect", mbtTypes: ["ScopedRef"] },
  "effect/References": { pkg: "Effect", mbtTypes: [] },

  // Schema
  "effect/Schema": { pkg: "Schema", mbtTypes: ["Schema", "SchemaWith"] },
  "effect/schema/Model": { pkg: "Schema", mbtTypes: ["Model"] },
  "effect/schema/VariantSchema": { pkg: "Schema", mbtTypes: ["VariantSchema"] },

  // Schedule
  "effect/Schedule": { pkg: "Schedule", mbtTypes: ["Schedule"] },

  // Stream, Sink, Channel, Pull, Take
  "effect/Stream": { pkg: "Stream", mbtTypes: ["Stream"] },
  "effect/Sink": { pkg: "Stream", mbtTypes: ["Sink"] },
  "effect/Channel": { pkg: "Stream", mbtTypes: ["Channel"] },
  "effect/Pull": { pkg: "Stream", mbtTypes: ["Pull"] },
  "effect/Take": { pkg: "Stream", mbtTypes: ["Take"] },

  // State & Concurrency
  "effect/Ref": { pkg: "State", mbtTypes: ["Ref"] },
  "effect/Deferred": { pkg: "State", mbtTypes: ["Deferred"] },
  "effect/Queue": { pkg: "State", mbtTypes: ["Queue"] },
  "effect/SubscriptionRef": { pkg: "State", extraPkgs: ["Stream"], mbtTypes: ["SubscriptionRef"] },
  "effect/SynchronizedRef": { pkg: "State", mbtTypes: ["SynchronizedRef"] },
  "effect/PubSub": { pkg: "State", extraPkgs: ["Stream"], mbtTypes: ["PubSub", "Subscription"] },
  "effect/Latch": { pkg: "State", mbtTypes: ["Latch"] },
  "effect/Semaphore": { pkg: "State", mbtTypes: ["Semaphore"] },
  "effect/Cache": { pkg: "State", mbtTypes: ["Cache"] },
  "effect/Pool": { pkg: "State", mbtTypes: ["Pool"] },
  "effect/FiberSet": { pkg: "State", mbtTypes: ["FiberSet"] },
  "effect/FiberMap": { pkg: "State", mbtTypes: ["FiberMap"] },
  "effect/TxRef": { pkg: "State", mbtTypes: ["TxRef"] },
  "effect/PartitionedSemaphore": { pkg: "State", mbtTypes: ["PartitionedSemaphore"] },
  "effect/ScopedCache": { pkg: "State", mbtTypes: ["ScopedCache"] },
  "effect/TxChunk": { pkg: "State", mbtTypes: ["TxChunk"] },
  "effect/TxDeferred": { pkg: "State", mbtTypes: ["TxDeferred"] },
  "effect/TxHashMap": { pkg: "State", mbtTypes: ["TxHashMap"] },
  "effect/TxHashSet": { pkg: "State", mbtTypes: ["TxHashSet"] },
  "effect/TxPriorityQueue": { pkg: "State", mbtTypes: ["TxPriorityQueue"] },
  "effect/TxPubSub": { pkg: "State", mbtTypes: ["TxPubSub"] },
  "effect/TxQueue": { pkg: "State", mbtTypes: ["TxQueue"] },
  "effect/TxReentrantLock": { pkg: "State", mbtTypes: ["TxReentrantLock"] },
  "effect/TxSemaphore": { pkg: "State", mbtTypes: ["TxSemaphore"] },
  "effect/TxSubscriptionRef": { pkg: "State", mbtTypes: ["TxSubscriptionRef"] },

  // Reactivity / Atom
  "effect/reactivity/Atom": { pkg: "Atom", extraPkgs: ["Persistence"], mbtTypes: ["Atom", "AtomRuntime"] },
  "effect/reactivity/AtomRef": { pkg: "Atom", mbtTypes: ["AtomRef", "ReadonlyAtomRef"] },
  "effect/reactivity/AtomRegistry": { pkg: "Atom", interfaces: ["AtomRegistry"], mbtTypes: ["Registry"] },
  "effect/reactivity/AtomHttpApi": { pkg: "Atom", mbtTypes: ["AtomHttpApi"] },
  "effect/reactivity/AtomRpc": { pkg: "Atom", mbtTypes: ["AtomRpc"] },
  "effect/reactivity/Hydration": { pkg: "Atom", mbtTypes: ["Hydration"] },
  "effect/reactivity/Reactivity": { pkg: "Atom", extraPkgs: ["Sql", "EventLog"], mbtTypes: ["Reactivity"] },

  // Config
  "effect/Config": { pkg: "Config", mbtTypes: ["Config"] },
  "effect/ConfigProvider": { pkg: "Config", mbtTypes: ["ConfigProvider"] },

  // Observability & Time (Observe)
  "effect/Clock": { pkg: "Observe", extraPkgs: ["Data"], mbtTypes: ["Clock"] },
  "effect/Logger": { pkg: "Observe", mbtTypes: ["Logger"] },
  "effect/LogLevel": { pkg: "Observe", mbtTypes: ["LogLevel"] },
  "effect/Tracer": { pkg: "Observe", mbtTypes: ["Tracer"] },
  "effect/Metric": { pkg: "Observe", mbtTypes: ["Counter", "Gauge", "Histogram", "Frequency"] },
  "effect/observability/PrometheusMetrics": { pkg: "Observe", mbtTypes: [] },
  "effect/observability/Otlp": { pkg: "Observe", mbtTypes: [] },
  "effect/observability/OtlpExporter": { pkg: "Observe", mbtTypes: ["OtlpExporter"] },
  "effect/observability/OtlpLogger": { pkg: "Observe", mbtTypes: ["OtlpLogger"] },
  "effect/observability/OtlpMetrics": { pkg: "Observe", mbtTypes: ["OtlpMetrics"] },
  "effect/observability/OtlpProxy": { pkg: "Observe", mbtTypes: ["OtlpProxy"] },
  "effect/observability/OtlpResource": { pkg: "Observe", mbtTypes: ["OtlpResource"] },
  "effect/observability/OtlpSerialization": { pkg: "Observe", mbtTypes: ["OtlpSerialization"] },
  "effect/observability/OtlpTracer": { pkg: "Observe", mbtTypes: ["OtlpTracer"] },

  // FileSystem, Path, Process, Persistence
  "effect/FileSystem": { pkg: "FileSystem", interfaces: ["FileSystem"], mbtTypes: ["FileSystem", "FileInfo", "WatchEvent"] },
  "effect/PlatformError": { pkg: "FileSystem", mbtTypes: ["PlatformError", "Reason"] },
  "effect/ByteSize": { pkg: "FileSystem", mbtTypes: [] },
  "effect/Path": { pkg: "Path", interfaces: ["Path"], mbtTypes: ["Path", "ParsedPath", "FileUrl"] },
  "effect/process/ChildProcess": { pkg: "Process", mbtTypes: ["Command"] },
  "effect/process/ChildProcessSpawner": { pkg: "Process", interfaces: ["ChildProcessSpawner"], mbtTypes: ["ChildProcessSpawner", "ChildProcessHandle"] },
  "effect/process/CommandLine": { pkg: "Process", mbtTypes: ["CommandLine"] },
  "effect/persistence/KeyValueStore": { pkg: "Persistence", interfaces: ["KeyValueStore"], mbtTypes: ["KeyValueStore", "SchemaStore"] },
  "effect/persistence/CircuitBreaker": { pkg: "Persistence", mbtTypes: ["CircuitBreaker", "TripPolicy", "BreakerState"] },
  "effect/persistence/RateLimiter": { pkg: "Persistence", mbtTypes: ["RateLimiter", "ConsumeResult"] },
  "effect/persistence/PersistedCache": { pkg: "Persistence", mbtTypes: ["PersistedCache"] },
  "effect/persistence/PersistedQueue": { pkg: "Persistence", mbtTypes: ["PersistedQueue"] },
  "effect/persistence/Redis": { pkg: "Persistence", mbtTypes: ["Redis"] },
  "effect/persistence/UserDirectories": { pkg: "Persistence", mbtTypes: ["UserDirectories"] },

  // HTTP, RPC, HttpApi
  "effect/http/HttpClient": { pkg: "Http", interfaces: ["HttpClient"], mbtTypes: ["HttpClient"] },
  "effect/http/HttpClientRequest": { pkg: "Http", mbtTypes: ["HttpClientRequest"] },
  "effect/http/HttpClientResponse": { pkg: "Http", interfaces: ["HttpClientResponse"], mbtTypes: ["HttpClientResponse"] },
  "effect/http/HttpClientError": { pkg: "Http", mbtTypes: ["HttpClientError", "HttpErrorReason"] },
  "effect/http/Headers": { pkg: "Http", mbtTypes: ["Headers"] },
  "effect/http/UrlParams": { pkg: "Http", mbtTypes: ["UrlParams"] },
  "effect/http/FetchHttpClient": { pkg: "Http", mbtTypes: [] },
  "effect/http/Cookies": { pkg: "Http", mbtTypes: ["Cookies"] },
  "effect/http/Etag": { pkg: "Http", mbtTypes: ["Etag"] },
  "effect/http/FindMyWay": { pkg: "Http", mbtTypes: ["FindMyWay"] },
  "effect/http/HttpBody": { pkg: "Http", mbtTypes: ["HttpBody"] },
  "effect/http/HttpEffect": { pkg: "Http", mbtTypes: ["HttpEffect"] },
  "effect/http/HttpIncomingMessage": { pkg: "Http", mbtTypes: ["HttpIncomingMessage"] },
  "effect/http/HttpMethod": { pkg: "Http", mbtTypes: ["HttpMethod"] },
  "effect/http/HttpMiddleware": { pkg: "Http", mbtTypes: ["HttpMiddleware"] },
  "effect/http/HttpPlatform": { pkg: "Http", mbtTypes: ["HttpPlatform"] },
  "effect/http/HttpServerError": { pkg: "Http", mbtTypes: ["HttpServerError"] },
  "effect/http/HttpServerRequest": { pkg: "Http", mbtTypes: ["HttpServerRequest"] },
  "effect/http/HttpServerRespondable": { pkg: "Http", mbtTypes: ["HttpServerRespondable"] },
  "effect/http/HttpServerResponse": { pkg: "Http", mbtTypes: ["HttpServerResponse"] },
  "effect/http/HttpStaticServer": { pkg: "Http", mbtTypes: ["HttpStaticServer"] },
  "effect/http/HttpStatus": { pkg: "Http", mbtTypes: ["HttpStatus"] },
  "effect/http/HttpTraceContext": { pkg: "Http", mbtTypes: ["HttpTraceContext"] },
  "effect/http/Mime": { pkg: "Http", mbtTypes: ["Mime"] },
  "effect/http/Multipart": { pkg: "Http", mbtTypes: ["Multipart"] },
  "effect/http/MultipartParser": { pkg: "Http", mbtTypes: ["MultipartParser"] },
  "effect/http/ProblemDetails": { pkg: "Http", mbtTypes: ["ProblemDetails"] },
  "effect/http/Template": { pkg: "Http", mbtTypes: ["Template"] },
  "effect/http/Url": { pkg: "Http", mbtTypes: ["Url"] },

  "effect/http/HttpRouter": { pkg: "HttpApi", mbtTypes: [] },
  "effect/http/HttpServer": { pkg: "HttpApi", mbtTypes: [] },
  "effect/http-api/HttpApi": { pkg: "HttpApi", mbtTypes: ["HttpApi"] },
  "effect/http-api/HttpApiGroup": { pkg: "HttpApi", mbtTypes: ["ApiGroup"] },
  "effect/http-api/HttpApiEndpoint": { pkg: "HttpApi", mbtTypes: ["Endpoint", "EndpointRequest"] },
  "effect/http-api/HttpApiBuilder": { pkg: "HttpApi", mbtTypes: [] },
  "effect/http-api/HttpApiClient": { pkg: "HttpApi", mbtTypes: ["ApiClient"] },
  "effect/http-api/OpenApi": { pkg: "HttpApi", mbtTypes: [] },
  "effect/http-api/HttpApiMiddleware": { pkg: "HttpApi", mbtTypes: ["HttpApiMiddleware"] },
  "effect/http-api/HttpApiScalar": { pkg: "HttpApi", mbtTypes: ["HttpApiScalar"] },
  "effect/http-api/HttpApiSchema": { pkg: "HttpApi", mbtTypes: ["HttpApiSchema"] },
  "effect/http-api/HttpApiSecurity": { pkg: "HttpApi", mbtTypes: ["HttpApiSecurity"] },
  "effect/http-api/HttpApiSwagger": { pkg: "HttpApi", mbtTypes: ["HttpApiSwagger"] },
  "effect/http-api/HttpApiTest": { pkg: "HttpApi", mbtTypes: ["HttpApiTest"] },

  "effect/rpc/Rpc": { pkg: "Rpc", mbtTypes: ["Rpc", "RpcStream"] },
  "effect/rpc/RpcGroup": { pkg: "Rpc", mbtTypes: ["RpcGroup"] },
  "effect/rpc/RpcClient": { pkg: "Rpc", mbtTypes: ["RpcClient"] },
  "effect/rpc/RpcSchema": { pkg: "Rpc", mbtTypes: [] },
  "effect/rpc/RpcSerialization": { pkg: "Rpc", mbtTypes: [] },
  "effect/rpc/RpcTest": { pkg: "Rpc", mbtTypes: [] },
  "effect/rpc/OpenRpc": { pkg: "Rpc", mbtTypes: ["OpenRpc"] },
  "effect/rpc/RpcMiddleware": { pkg: "Rpc", mbtTypes: ["RpcMiddleware"] },
  "effect/rpc/RpcServer": { pkg: "Rpc", mbtTypes: ["RpcServer"] },
  "effect/rpc/RpcWorker": { pkg: "Rpc", mbtTypes: ["RpcWorker"] },

  // SQL
  "effect/sql/SqlClient": { pkg: "Sql", interfaces: ["SqlClient"], mbtTypes: ["SqlClient", "Row"] },
  "effect/sql/SqlSchema": { pkg: "Sql", mbtTypes: [] },
  "effect/sql/SqlError": { pkg: "Sql", mbtTypes: ["SqlError", "SqlErrorKind"] },
  "effect/sql/Migrator": { pkg: "Sql", mbtTypes: [] },
  "effect/sql/Statement": { pkg: "Sql", mbtTypes: [] },
  "effect/sql/MigratorFileSystem": { pkg: "Sql", mbtTypes: ["MigratorFileSystem"] },
  "effect/sql/SqlConnection": { pkg: "Sql", mbtTypes: ["SqlConnection"] },
  "effect/sql/SqlModel": { pkg: "Sql", mbtTypes: ["SqlModel"] },
  "effect/sql/SqlResolver": { pkg: "Sql", mbtTypes: ["SqlResolver"] },
  "effect/sql/SqlStream": { pkg: "Sql", mbtTypes: ["SqlStream"] },

  // AI & MCP
  "effect/ai/LanguageModel": { pkg: "Ai", interfaces: ["Service"], mbtTypes: ["LanguageModel"] },
  "effect/ai/Chat": { pkg: "Ai", interfaces: ["Service"], mbtTypes: ["Chat"] },
  "effect/ai/EmbeddingModel": { pkg: "Ai", interfaces: ["Service"], mbtTypes: ["EmbeddingModel"] },
  "effect/ai/Prompt": { pkg: "Ai", mbtTypes: ["Prompt"] },
  "effect/ai/Tool": { pkg: "Ai", mbtTypes: ["Tool"] },
  "effect/ai/Toolkit": { pkg: "Ai", mbtTypes: ["Toolkit"] },
  "effect/ai/AgUi": { pkg: "Ai", mbtTypes: ["AgUi"] },
  "effect/ai/AgUiSchema": { pkg: "Ai", mbtTypes: ["AgUiSchema"] },
  "effect/ai/AgUiServer": { pkg: "Ai", mbtTypes: ["AgUiServer"] },
  "effect/ai/IdGenerator": { pkg: "Ai", mbtTypes: ["IdGenerator"] },
  "effect/ai/Model": { pkg: "Ai", mbtTypes: ["Model"] },
  "effect/ai/DecisionModel": { pkg: "Ai", interfaces: ["Service"], mbtTypes: ["DecisionModel"] },
  "effect/ai/Telemetry": { pkg: "Ai", mbtTypes: ["Telemetry"] },
  "effect/ai/Tokenizer": { pkg: "Ai", mbtTypes: ["Tokenizer"] },
  "effect/ai/WorkloadIdentity": { pkg: "Ai", mbtTypes: ["WorkloadIdentity"] },
  "effect/ai/McpServer": { pkg: "Mcp", mbtTypes: ["McpServer"] },
  "effect/ai/McpClient": { pkg: "Mcp", mbtTypes: ["McpClient"] },
  "effect/ai/McpProtocol": { pkg: "Mcp", mbtTypes: [] },
  "effect/ai/McpTest": { pkg: "Mcp", mbtTypes: [] },

  // CLI
  "effect/cli/Flag": { pkg: "Cli", mbtTypes: ["Flag"] },
  "effect/cli/Argument": { pkg: "Cli", mbtTypes: ["Argument"] },
  "effect/cli/Command": { pkg: "Cli", mbtTypes: ["Command"] },
  "effect/cli/CliConfig": { pkg: "Cli", mbtTypes: [] },
  "effect/cli/Completions": { pkg: "Cli", mbtTypes: ["Completions"] },
  "effect/cli/GlobalFlag": { pkg: "Cli", mbtTypes: ["GlobalFlag"] },
  "effect/cli/Prompt": { pkg: "Cli", mbtTypes: ["Prompt"] },

  // Workflow, EventLog, Cluster
  "effect/workflow/Workflow": { pkg: "Workflow", mbtTypes: ["Workflow"] },
  "effect/workflow/Activity": { pkg: "Workflow", mbtTypes: [] },
  "effect/workflow/DurableClock": { pkg: "Workflow", mbtTypes: [] },
  "effect/workflow/DurableDeferred": { pkg: "Workflow", mbtTypes: ["DurableDeferred"] },
  "effect/workflow/WorkflowEngine": { pkg: "Workflow", mbtTypes: ["WorkflowEngine"] },
  "effect/workflow/DurableQueue": { pkg: "Workflow", mbtTypes: ["DurableQueue"] },
  "effect/workflow/WorkflowProxy": { pkg: "Workflow", mbtTypes: ["WorkflowProxy"] },
  "effect/workflow/WorkflowProxyServer": { pkg: "Workflow", mbtTypes: ["WorkflowProxyServer"] },

  "effect/eventlog/EventGroup": { pkg: "EventLog", mbtTypes: ["EventGroup", "EventDef"] },
  "effect/eventlog/EventJournal": { pkg: "EventLog", mbtTypes: ["EventJournal"] },
  "effect/eventlog/EventLog": { pkg: "EventLog", mbtTypes: ["EventLog"] },
  "effect/eventlog/EventLogEncryption": { pkg: "EventLog", mbtTypes: [] },
  "effect/eventlog/EventLogRemote": { pkg: "EventLog", mbtTypes: ["EventLogRemote"] },
  "effect/eventlog/EventLogServer": { pkg: "EventLog", mbtTypes: ["EventLogServer"] },
  "effect/eventlog/EventLogServerEncrypted": { pkg: "EventLog", mbtTypes: ["EventLogServerEncrypted"] },
  "effect/eventlog/EventLogServerUnencrypted": { pkg: "EventLog", mbtTypes: ["EventLogServerUnencrypted"] },
  "effect/eventlog/EventLogSessionAuth": { pkg: "EventLog", mbtTypes: ["EventLogSessionAuth"] },
  "effect/eventlog/SqlEventJournal": { pkg: "EventLog", mbtTypes: ["SqlEventJournal"] },
  "effect/eventlog/SqlEventLogServerEncrypted": { pkg: "EventLog", mbtTypes: ["SqlEventLogServerEncrypted"] },
  "effect/eventlog/SqlEventLogServerUnencrypted": { pkg: "EventLog", mbtTypes: ["SqlEventLogServerUnencrypted"] },

  "effect/cluster/Entity": { pkg: "Cluster", mbtTypes: ["Entity", "EntityClient"] },
  "effect/cluster/Sharding": { pkg: "Cluster", mbtTypes: ["Sharding"] },
  "effect/cluster/ShardingConfig": { pkg: "Cluster", mbtTypes: [] },
  "effect/cluster/TestRunner": { pkg: "Cluster", mbtTypes: [] },
  "effect/cluster/*": { pkg: "Cluster" },

  // Encoding
  "effect/encoding/Base64": { pkg: "Encoding", mbtTypes: [] },
  "effect/encoding/Base64Url": { pkg: "Encoding", mbtTypes: [] },
  "effect/encoding/Hex": { pkg: "Encoding", mbtTypes: [] },
  "effect/encoding/Toml": { pkg: "Encoding", mbtTypes: [] },
  "effect/encoding/Yaml": { pkg: "Encoding", mbtTypes: [] },
  "effect/encoding/Ini": { pkg: "Encoding", mbtTypes: [] },
  "effect/encoding/Json5": { pkg: "Encoding", mbtTypes: [] },
  "effect/encoding/Jsonc": { pkg: "Encoding", mbtTypes: [] },
  "effect/encoding/Csv": { pkg: "Encoding", mbtTypes: [] },
  "effect/encoding/Ndjson": { pkg: "Encoding", mbtTypes: [] },
  "effect/encoding/Sse": { pkg: "Encoding", mbtTypes: ["SseEvent"] },
  "effect/encoding/JsonArray": { pkg: "Encoding", mbtTypes: ["JsonArray"] },
  "effect/encoding/SchemaBinary": { pkg: "Encoding", mbtTypes: ["SchemaBinary"] },
  "effect/encoding/Tar": { pkg: "Encoding", mbtTypes: ["Tar"] },
  "effect/encoding/Xml": { pkg: "Encoding", mbtTypes: ["Xml"] },
  "effect/encoding/Zip": { pkg: "Encoding", mbtTypes: ["Zip"] },

  // Crypto vs Jose (clean domain split)
  "effect/crypto/Digest": { pkg: "Crypto", mbtTypes: ["Digest"] },
  "effect/crypto/Mac": { pkg: "Crypto", mbtTypes: ["Mac", "HmacKey"] },
  "effect/crypto/Aead": { pkg: "Crypto", mbtTypes: ["Aead", "AeadKey"] },
  "effect/crypto/Signature": { pkg: "Crypto", mbtTypes: ["Signature"] },
  "effect/crypto/SecureRandom": { pkg: "Crypto", mbtTypes: ["SecureRandom"] },
  "effect/crypto/Kdf": { pkg: "Crypto", mbtTypes: ["Kdf"] },
  "effect/crypto/KeyAgreement": { pkg: "Crypto", mbtTypes: ["KeyAgreement"] },
  "effect/crypto/KeyWrap": { pkg: "Crypto", mbtTypes: ["KeyWrap"] },
  "effect/crypto/Password": { pkg: "Crypto", mbtTypes: ["Password"] },
  "effect/crypto/WebCrypto": { pkg: "Crypto", mbtTypes: ["WebCrypto"] },

  "effect/jose/Jwt": { pkg: "Jose", mbtTypes: ["JwtSecretKey"] },
  "effect/jose/Jwk": { pkg: "Jose", mbtTypes: ["JwtSecretKey"] },
  "effect/jose/Jwe": { pkg: "Jose", mbtTypes: ["Jwe"] },
  "effect/jose/Jwks": { pkg: "Jose", mbtTypes: ["Jwks"] },
  "effect/jose/Jws": { pkg: "Jose", mbtTypes: ["Jws"] },

  // Socket
  "effect/socket/Socket": { pkg: "Socket", mbtTypes: ["Socket", "SocketReader", "SocketWriter", "WebSocketConstructor"] },
  "effect/socket/DatagramSocket": { pkg: "Socket", mbtTypes: ["DatagramSocket"] },
  "effect/socket/SocketServer": { pkg: "Socket", mbtTypes: ["SocketServer"] },

  // GraphQL, Protobuf, Data
  "effect/graphql/GraphQL": { pkg: "GraphQL", mbtTypes: ["Operation", "Subscription"] },
  "effect/graphql/GraphQLGroup": { pkg: "GraphQL", mbtTypes: ["GraphQLGroup"] },
  "effect/graphql/GraphQLClient": { pkg: "GraphQL", mbtTypes: ["GraphQLClient"] },
  "effect/graphql/GraphQLClientError": { pkg: "GraphQL", mbtTypes: ["GraphQLError", "GraphQLErrorKind"] },
  "effect/graphql/GraphQLProtocol": { pkg: "GraphQL", mbtTypes: ["GraphQLProtocol"] },
  "effect/graphql/GraphQLResolver": { pkg: "GraphQL", mbtTypes: ["Resolver"] },
  "effect/graphql/GraphQLMiddleware": { pkg: "GraphQL", mbtTypes: ["GraphQLMiddleware"] },
  "effect/protobuf/ProtobufWriter": { pkg: "Protobuf", mbtTypes: ["ProtobufWriter", "WireType"] },
  "effect/protobuf/ProtobufReader": { pkg: "Protobuf", mbtTypes: ["ProtobufReader", "WireType"] },
  "effect/protobuf/ProtobufDescriptor": { pkg: "Protobuf", mbtTypes: ["DescriptorRegistry", "MessageDescriptor"] },
  "effect/protobuf/ProtobufMessage": { pkg: "Protobuf", mbtTypes: ["ProtobufMessage"] },
  "effect/JsonPatch": { pkg: "Data", mbtTypes: ["JsonPatch"] },
  "effect/JsonPointer": { pkg: "Data", mbtTypes: [] },
  "effect/Cron": { pkg: "Data", extraPkgs: ["Schedule"], mbtTypes: ["Cron"] },
  "effect/SemVer": { pkg: "Data", mbtTypes: ["SemVer"] },
  "effect/SemVerRange": { pkg: "Data", mbtTypes: ["SemVerRange"] },
  "effect/DateTime": { pkg: "Data", mbtTypes: ["DateTime", "Utc", "Zoned", "TimeZone"] },

  // Testing vs DevTools (clean domain split)
  "effect/Arbitrary": { pkg: "Testing", mbtTypes: ["Arbitrary", "Counterexample"] },
  "effect/Console": { pkg: "Testing", mbtTypes: [] },
  "effect/testing/TestConsole": { pkg: "Testing", mbtTypes: [] },
  "effect/testing/TestClock": { pkg: "Testing", mbtTypes: [] },

  "effect/devtools/DevTools": { pkg: "DevTools", mbtTypes: [] },
  "effect/devtools/DevToolsClient": { pkg: "DevTools", mbtTypes: ["DevToolsClient"] },
  "effect/devtools/DevToolsSchema": { pkg: "DevTools", mbtTypes: ["DevToolsSchema"] },
  "effect/devtools/DevToolsServer": { pkg: "DevTools", mbtTypes: ["DevToolsServer"] },

  // Providers, Chat, Net, Workers
  "effect/Redacted": { pkg: "Providers", mbtTypes: ["Redacted"] },
  "effect/Stdio": { pkg: "Providers", mbtTypes: ["Stdio"] },
  "effect/Terminal": { pkg: "Providers", mbtTypes: ["Terminal"] },
  "effect/chat/*": { pkg: "Chat" },
  "effect/net/*": { pkg: "Net" },
  "effect/workers/*": { pkg: "Workers" },
}

// Legacy alias kept for parity with gen-effect discovery
export const EXPANDED_EFFECT_MODULES = Object.fromEntries(
  Object.entries(EFFECT_MODULE_MAP).map(([spec, info]) => [spec, info.pkg]),
)

// 3. Cross-package Effect Context.Service capabilities known to `opraying/effect`
export const KNOWN_MBT_SERVICES = {
  Scope: { pkg: "Effect", type: "@Effect.Scope", trait: "@Effect.HasScope", cap: "scope_cap" },
  FileSystem: { pkg: "FileSystem", type: "@FileSystem.FileSystem", trait: "@FileSystem.HasFileSystem", cap: "file_system_cap" },
  Path: { pkg: "Path", type: "@Path.Path", trait: "@Path.HasPath", cap: "path_cap" },
  ChildProcessSpawner: { pkg: "Process", type: "@Process.ChildProcessSpawner", trait: "@Process.HasChildProcessSpawner", cap: "child_process_spawner_cap" },
  AtomRegistry: { pkg: "Atom", type: "@Atom.Registry", trait: "@Atom.HasRegistry", cap: "registry_cap" },
  KeyValueStore: { pkg: "Persistence", type: "@Persistence.KeyValueStore", trait: "@Persistence.HasKeyValueStore", cap: "key_value_store_cap" },
  CircuitBreaker: { pkg: "Persistence", type: "@Persistence.CircuitBreaker", trait: "@Persistence.HasCircuitBreaker", cap: "circuit_breaker_cap" },
  RateLimiter: { pkg: "Persistence", type: "@Persistence.RateLimiter", trait: "@Persistence.HasRateLimiter", cap: "rate_limiter_cap" },
  HttpClient: { pkg: "Http", type: "@Http.HttpClient", trait: "@Http.HasHttpClient", cap: "http_client_cap" },
  SqlClient: { pkg: "Sql", type: "@Sql.SqlClient", trait: "@Sql.HasSqlClient", cap: "sql_client_cap" },
  LanguageModel: { pkg: "Ai", type: "@Ai.LanguageModel", trait: "@Ai.HasLanguageModel", cap: "language_model_cap" },
  DecisionModel: { pkg: "Ai", type: "@Ai.DecisionModel", trait: "@Ai.HasDecisionModel", cap: "decision_model_cap" },
  EmbeddingModel: { pkg: "Ai", type: "@Ai.EmbeddingModel", trait: "@Ai.HasEmbeddingModel", cap: "embedding_model_cap" },
  ToolHandlers: { pkg: "Ai", type: "@Ai.ToolHandlers", trait: "@Ai.HasToolHandlers", cap: "tool_handlers_cap" },
  Stdio: { pkg: "Providers", type: "@Providers.Stdio", trait: "@Providers.HasStdio", cap: "stdio_cap" },
  Terminal: { pkg: "Providers", type: "@Providers.Terminal", trait: "@Providers.HasTerminal", cap: "terminal_cap" },
  WorkflowEngine: { pkg: "Workflow", type: "@Workflow.WorkflowEngine", trait: "@Workflow.HasWorkflowEngine", cap: "workflow_engine_cap" },
  EventLog: { pkg: "EventLog", type: "@EventLog.EventLog", trait: "@EventLog.HasEventLog", cap: "event_log_cap" },
  EventJournal: { pkg: "EventLog", type: "@EventLog.EventJournal", trait: "@EventLog.HasEventJournal", cap: "event_journal_cap" },
  Sharding: { pkg: "Cluster", type: "@Cluster.Sharding", trait: "@Cluster.HasSharding", cap: "sharding_cap" },
  McpServer: { pkg: "Mcp", type: "@Mcp.McpServer", trait: "@Mcp.HasMcpServer", cap: "mcp_server_cap" },
  Digest: { pkg: "Crypto", type: "@Crypto.Digest", trait: "@Crypto.HasDigest", cap: "digest_cap" },
  Mac: { pkg: "Crypto", type: "@Crypto.Mac", trait: "@Crypto.HasMac", cap: "mac_cap" },
  Aead: { pkg: "Crypto", type: "@Crypto.Aead", trait: "@Crypto.HasAead", cap: "aead_cap" },
  Signature: { pkg: "Crypto", type: "@Crypto.Signature", trait: "@Crypto.HasSignature", cap: "signature_cap" },
  SecureRandom: { pkg: "Crypto", type: "@Crypto.SecureRandom", trait: "@Crypto.HasSecureRandom", cap: "secure_random_cap" },
  Socket: { pkg: "Socket", type: "@Socket.Socket", trait: "@Socket.HasSocket", cap: "socket_cap" },
  WebSocketConstructor: { pkg: "Socket", type: "@Socket.WebSocketConstructor", trait: "@Socket.HasWebSocketConstructor", cap: "web_socket_constructor_cap" },
  GraphQLClient: { pkg: "GraphQL", type: "@GraphQL.GraphQLClient", trait: "@GraphQL.HasGraphQLClient", cap: "graphql_client_cap" },
  GraphQLProtocol: { pkg: "GraphQL", type: "@GraphQL.GraphQLProtocol", trait: "@GraphQL.HasGraphQLProtocol", cap: "graphql_protocol_cap" },
}

// Service aliases returned by driver packages (`PgClient | SqlClient` -> provides `SqlClient`)
export const DRIVER_PROVIDED_SERVICES = {
  PgClient: "SqlClient",
  MysqlClient: "SqlClient",
  MssqlClient: "SqlClient",
  ClickhouseClient: "SqlClient",
  LibsqlClient: "SqlClient",
  D1Client: "SqlClient",
  SqliteClient: "SqlClient",
}

// Phase 10 WS-1: Non-service hand-written & generated `#external` types exported by lower-layer packages
// so higher-layer packages reference the real MoonBit type instead of duplicating opaque handles.
export const KNOWN_MBT_TYPES = {
  Duration: { pkg: "Effect", type: "@Effect.Duration" },
  ExecutionPlan: { pkg: "Effect", type: "@Effect.ExecutionPlan" },
  Span: { pkg: "Effect", type: "@Effect.Span" },
  MemoMap: { pkg: "Effect", type: "@Effect.MemoMap" },
  Context: { pkg: "Effect", type: "@Effect.Context" },
  Cause: { pkg: "Effect", type: "@Effect.CauseRaw", excludePkgs: ["Effect", "Schema"] },
  Exit: { pkg: "Effect", type: "@Effect.ExitRaw", excludePkgs: ["Effect", "Schema"] },
  ExternalSpan: { pkg: "Observe", type: "@Observe.ExternalSpan" },
  ByteSize: { pkg: "FileSystem", type: "@FileSystem.ByteSize" },
  DateTime: { pkg: "Data", type: "@Data.DateTime" },
  Utc: { pkg: "Data", type: "@Data.Utc" },
  Zoned: { pkg: "Data", type: "@Data.Zoned" },
  TimeZone: { pkg: "Data", type: "@Data.TimeZone" },
  Cron: { pkg: "Data", type: "@Data.Cron" },
  SemVer: { pkg: "Data", type: "@Data.SemVer" },
  SemVerRange: { pkg: "Data", type: "@Data.SemVerRange" },
  JsonPatch: { pkg: "Data", type: "@Data.JsonPatch" },
  Latch: { pkg: "State", type: "@State.Latch" },
  Semaphore: { pkg: "State", type: "@State.Semaphore" },
  TxQueue: { pkg: "State", type: "@State.TxQueue" },
  TxDeferred: { pkg: "State", type: "@State.TxDeferred" },
  TxHashMap: { pkg: "State", type: "@State.TxHashMap" },
  TxHashSet: { pkg: "State", type: "@State.TxHashSet" },
  TxSemaphore: { pkg: "State", type: "@State.TxSemaphore" },
  Chunk: { pkg: "State", type: "@State.Chunk" },
  SocketAddress: { pkg: "Net", type: "@Net.SocketAddress" },
  DatagramSocketError: { pkg: "Socket", type: "@Socket.DatagramSocketError" },
  Headers: { pkg: "Http", type: "@Http.Headers" },
  UrlParams: { pkg: "Http", type: "@Http.UrlParams" },
  Cookies: { pkg: "Http", type: "@Http.Cookies" },
  HttpClientRequest: { pkg: "Http", type: "@Http.HttpClientRequest" },
  HttpClientResponse: { pkg: "Http", type: "@Http.HttpClientResponse" },
  HttpBody: { pkg: "Http", type: "@Http.HttpBody" },
  HttpServerRequest: { pkg: "Http", type: "@Http.HttpServerRequest" },
  HttpServerResponse: { pkg: "Http", type: "@Http.HttpServerResponse" },
  Row: { pkg: "Sql", type: "@Sql.Row" },
  Fragment: { pkg: "Sql", type: "@Sql.Fragment" },
  ResolvedMigration: { pkg: "Sql", type: "@Sql.ResolvedMigration" },
  HttpApi: { pkg: "HttpApi", type: "@HttpApi.HttpApi" },
  Prompt: { pkg: "Ai", type: "@Ai.Prompt", excludePkgs: ["Cli"] },
  Toolkit: { pkg: "Ai", type: "@Ai.Toolkit" },
  JsonSchema: { pkg: "Ai", type: "@Ai.JsonSchema" },
  Command: { pkg: "Process", type: "@Process.Command", excludePkgs: ["Cli"] },
}

// 3b. Phase 9C (Q4 + Round 2 #1/#5): Registry mapping concrete TS error names -> MoonBit suberror + full-fidelity `from_raw` decoder
export const ERROR_DECODER_REGISTRY = {
  PlatformError: {
    pkg: "FileSystem",
    mbtType: "PlatformError",
    tsTags: ["PlatformError"],
    fromRawFn: "PlatformError::from_raw",
  },
  BadArgument: {
    pkg: "FileSystem",
    mbtType: "PlatformError",
    tsTags: ["BadArgument", "PlatformError"],
    fromRawFn: "PlatformError::from_raw",
  },
  SqlError: {
    pkg: "Sql",
    mbtType: "SqlError",
    tsTags: ["SqlError"],
    fromRawFn: "SqlError::from_raw",
  },
  HttpClientError: {
    pkg: "Http",
    mbtType: "HttpClientError",
    tsTags: [
      "HttpClientError",
      "TransportError",
      "StatusCodeError",
      "DecodeError",
      "EncodeError",
      "InvalidUrlError",
      "EmptyBodyError",
    ],
    fromRawFn: "HttpClientError::from_raw",
  },
  SchemaError: {
    pkg: "Schema",
    mbtType: "SchemaError",
    tsTags: ["SchemaError"],
    fromRawFn: "SchemaError::from_raw",
  },
  AiError: {
    pkg: "Ai",
    mbtType: "AiError",
    tsTags: ["AiError"],
    fromRawFn: "AiError::from_raw",
  },
  ConfigError: {
    pkg: "Config",
    mbtType: "ConfigError",
    tsTags: ["ConfigError"],
    fromRawFn: "ConfigError::from_raw",
  },
  CryptoError: {
    pkg: "Crypto",
    mbtType: "CryptoError",
    tsTags: ["CryptoError"],
    fromRawFn: "CryptoError::from_raw",
  },
  JoseError: {
    pkg: "Jose",
    mbtType: "JoseError",
    tsTags: ["JoseError", "JwtError"],
    fromRawFn: "JoseError::from_raw",
  },
  SocketError: {
    pkg: "Socket",
    mbtType: "SocketError",
    tsTags: ["SocketError"],
    fromRawFn: "SocketError::from_raw",
  },
  NetAddressError: {
    pkg: "Net",
    mbtType: "NetAddressError",
    tsTags: ["NetAddressError"],
    fromRawFn: "NetAddressError::from_raw",
  },
  KeyValueStoreError: {
    pkg: "Persistence",
    mbtType: "KeyValueStoreError",
    tsTags: ["KeyValueStoreError"],
    fromRawFn: "KeyValueStoreError::from_raw",
  },
  CircuitBreakerError: {
    pkg: "Persistence",
    mbtType: "CircuitBreakerError",
    tsTags: ["CircuitBreakerError", "CircuitOpen", "CircuitHalfOpen"],
    fromRawFn: "CircuitBreakerError::from_raw",
  },
  RateLimiterError: {
    pkg: "Persistence",
    mbtType: "RateLimiterError",
    tsTags: ["RateLimiterError", "RateLimitExceeded"],
    fromRawFn: "RateLimiterError::from_raw",
  },
  EncodingError: {
    pkg: "Encoding",
    mbtType: "EncodingError",
    tsTags: ["EncodingError", "Base64DecodeError", "HexDecodeError"],
    fromRawFn: "EncodingError::from_raw",
  },
  DataError: {
    pkg: "Data",
    mbtType: "DataError",
    tsTags: ["DataError"],
    fromRawFn: "DataError::from_raw",
  },
  McpError: {
    pkg: "Mcp",
    mbtType: "McpError",
    tsTags: ["McpError"],
    fromRawFn: "McpError::from_raw",
  },
  McpClientError: {
    pkg: "Mcp",
    mbtType: "McpError",
    tsTags: ["McpClientError"],
    fromRawFn: "McpError::from_raw",
  },
  CliError: {
    pkg: "Cli",
    mbtType: "CliError",
    tsTags: ["CliError"],
    fromRawFn: "CliError::from_raw",
  },
  GraphQLClientError: {
    pkg: "GraphQL",
    mbtType: "GraphQLError",
    tsTags: ["GraphQLClientError"],
    fromRawFn: "GraphQLError::from_raw",
  },
  RpcClientError: {
    pkg: "Rpc",
    mbtType: "RpcTransportError",
    tsTags: ["RpcClientError"],
    fromRawFn: "RpcTransportError::from_raw",
  },
  NoSuchElementError: {
    pkg: "Effect",
    mbtType: "NoSuchElementError",
    tsTags: ["NoSuchElementError"],
    fromRawFn: "NoSuchElementError::from_raw",
  },
  TimeoutError: {
    pkg: "Effect",
    mbtType: "TimeoutError",
    tsTags: ["TimeoutError"],
    fromRawFn: "TimeoutError::from_raw",
  },
  ProtobufError: {
    pkg: "Protobuf",
    mbtType: "ProtobufError",
    tsTags: ["ProtobufError"],
    fromRawFn: "ProtobufError::from_raw",
  },
}

// Functions whose 2-tuple return second element is a guaranteed Int32 index (truncated via `| 0`)
export const INT32_RETURN_INDEX_FNS = new Set([
  "Stream.zipWithIndex",
])

// 3c. Phase 9C (Q2): Closed, reviewed module-keyed table of `number` params that are guaranteed Int32.
// All other `number` params/returns default symmetrically to `Double` (IEEE-754 float64).
export const INT32_PARAM_TABLE = new Set([
  // AI tools & embeddings
  "AnthropicTool.TextEditor_20250429.max_characters",
  "AnthropicTool.TextEditor_20250728.max_characters",
  "AnthropicTool.WebFetch_20250910.maxContentTokens",
  "AnthropicTool.WebFetch_20250910.maxUses",
  "AnthropicTool.WebSearch_20250305.maxUses",
  "OpenAiEmbeddingModel.withConfigOverride.dimensions",
  "OpenAiTool.ImageGeneration.output_compression",
  "OpenAiTool.ImageGeneration.partial_images",
  // Testing / Arbitrary
  "Arbitrary.array.maxLength",
  "Arbitrary.array.minLength",
  "Arbitrary.checkEffect.concurrency",
  "Arbitrary.checkEffect.maxDiscards",
  "Arbitrary.checkEffect.maxShrinks",
  "Arbitrary.checkEffect.runs",
  "Arbitrary.checkEffect.size",
  "Arbitrary.sampleEffect.count",
  "Arbitrary.sampleEffect.maxDiscards",
  "Arbitrary.sampleEffect.size",
  // CLI Argument / Flag / Prompt
  "Argument.atLeast.min",
  "Argument.atMost.max",
  "Argument.between.max",
  "Argument.between.min",
  "Argument.variadic.max",
  "Argument.variadic.min",
  "Flag.atLeast.min",
  "Flag.atMost.max",
  "Flag.between.max",
  "Flag.between.min",
  "Prompt.File.maxPerPage",
  // ByteSize / Process / Cause / Fiber / Context / Effect
  "ByteSize.format.precision",
  "Cause.interrupt.fiberId",
  "Cause.makeInterruptReason.fiberId",
  "ChildProcess.fdName.fd",
  "ConfigProvider.makeArray.length",
  "Context.makeUnsafe.maxDepth",
  "Deferred.interruptWith.fiberId",
  "DurableQueue.makeWorker.concurrency",
  "DurableQueue.worker.concurrency",
  "Effect.replicate.n",
  "Effect.replicateEffect.n",
  "Effect.yieldNowWith.priority",
  "Exit.interrupt.fiberId",
  "Fiber.interruptAllAs.fiberId",
  // FileSystem service methods (subsumed from gen-mbt)
  "FileSystem.chmod.mode",
  "FileSystem.chown.gid",
  "FileSystem.chown.uid",
  "FileSystem.makeDirectory.mode",
  "FileSystem.open.mode",
  "FileSystem.sink.mode",
  "FileSystem.stream.chunkSize",
  "FileSystem.truncate.length",
  "FileSystem.writeFile.mode",
  "FileSystem.writeFileString.mode",
  "Fiber.interruptAs.fiberId",
  "RequestResolver.batchN.n",
  // Channel / Stream / Sink
  "Channel.bind.bufferSize",
  "Channel.callback.bufferSize",
  "Channel.callbackArray.bufferSize",
  "Channel.flatMap.bufferSize",
  "Channel.fromIterableArray.chunkSize",
  "Channel.fromIteratorArray.chunkSize",
  "Channel.switchMap.bufferSize",
  "Sink.foldUntil.max",
  "Sink.take.n",
  "SqlStream.asyncPauseResume.bufferSize",
  "Stream.bind.bufferSize",
  "Stream.bindEffect.bufferSize",
  "Stream.callback.bufferSize",
  "Stream.drop.n",
  "Stream.dropRight.n",
  "Stream.flatMap.bufferSize",
  "Stream.flatten.bufferSize",
  "Stream.fromIterable.chunkSize",
  "Stream.fromIteratorSucceed.maxChunkSize",
  "Stream.groupBy.bufferSize",
  "Stream.groupByKey.bufferSize",
  "Stream.grouped.n",
  "Stream.groupedWithin.chunkSize",
  "Stream.range.chunkSize",
  "Stream.range.max",
  "Stream.range.min",
  "Stream.rechunk.size",
  "Stream.sliding.chunkSize",
  "Stream.slidingSize.chunkSize",
  "Stream.slidingSize.stepSize",
  "Stream.switchMap.bufferSize",
  "Stream.take.n",
  "Stream.takeRight.n",
  // State / Concurrency / STM
  "CircuitBreaker.consecutive.failures",
  "CircuitBreaker.rate.minimumCalls",
  "CircuitBreaker.rate.size",
  "PartitionedSemaphore.release.permits",
  "PartitionedSemaphore.take.permits",
  "PartitionedSemaphore.withPermits.permits",
  "PartitionedSemaphore.withPermitsIfAvailable.permits",
  "PubSub.makeAtomicUnbounded.replay",
  "PubSub.takeBetween.max",
  "PubSub.takeBetween.min",
  "PubSub.takeUpTo.max",
  "PubSub.unbounded.replay",
  "Queue.bounded.capacity",
  "Queue.dropping.capacity",
  "Queue.make.capacity",
  "Queue.sliding.capacity",
  "Queue.takeBetween.max",
  "Queue.takeBetween.min",
  "Queue.takeN.n",
  "Semaphore.make.permits",
  "Semaphore.makeUnsafe.permits",
  "Semaphore.release.permits",
  "Semaphore.resize.permits",
  "Semaphore.take.permits",
  "Semaphore.takeIfAvailable.permits",
  "Semaphore.takeScoped.permits",
  "Semaphore.withPermits.permits",
  "Semaphore.withPermitsIfAvailable.permits",
  "TxChunk.drop.n",
  "TxChunk.slice.end",
  "TxChunk.slice.start",
  "TxChunk.take.n",
  "TxHashMap.getHash.hash",
  "TxHashMap.hasHash.hash",
  "TxPriorityQueue.takeUpTo.n",
  "TxPubSub.bounded.capacity",
  "TxPubSub.dropping.capacity",
  "TxPubSub.sliding.capacity",
  "TxQueue.bounded.capacity",
  "TxQueue.dropping.capacity",
  "TxQueue.sliding.capacity",
  "TxQueue.takeBetween.max",
  "TxQueue.takeBetween.min",
  "TxQueue.takeN.n",
  "TxSemaphore.acquireN.n",
  "TxSemaphore.make.permits",
  "TxSemaphore.releaseN.n",
  "TxSemaphore.tryAcquireN.n",
  "TxSemaphore.withPermits.n",
  // Schedule / Schema (counts & lengths only — NOT numeric bounds/divisors!)
  "Schedule.recurs.times",
  "Schedule.upTo.times",
  "Schema.isBetweenCodePoints.maximum",
  "Schema.isBetweenCodePoints.minimum",
  "Schema.isBetweenLength.maximum",
  "Schema.isBetweenLength.minimum",
  "Schema.isBetweenProperties.maximum",
  "Schema.isBetweenProperties.minimum",
  "Schema.isBetweenSize.maximum",
  "Schema.isBetweenSize.minimum",
  "Schema.isMaxCodePoints.maxCodePoints",
  "Schema.isMaxLength.maxLength",
  "Schema.isMaxProperties.maxProperties",
  "Schema.isMaxSize.maxSize",
  "Schema.isMinCodePoints.minCodePoints",
  "Schema.isMinLength.minLength",
  "Schema.isMinProperties.minProperties",
  "Schema.isMinSize.minSize",
  "SchemaBinary.fieldId.id",
  // HTTP / Net / Socket / Cluster
  "BunDatagramSocket.layer.ttl",
  "BunDatagramSocket.make.ttl",
  "BunDns.make.tries",
  "BunSocket.fromDuplex.chunkSize",
  "FindMyWay.make.maxParamLength",
  "GraphQLClientError.isFatalCloseCode.code",
  "Host.hostPort.port",
  "Host.hostPortUnsafe.port",
  "HttpApiSchema.Empty.code",
  "HttpApiSchema.asMultipart.maxParts",
  "HttpApiSchema.asMultipartStream.maxParts",
  "HttpBody.file.chunkSize",
  "HttpBody.fileFromInfo.chunkSize",
  "HttpClient.followRedirects.maxRedirects",
  "HttpClient.retryTransient.times",
  "HttpClientRequest.bodyFile.chunkSize",
  "HttpServerResponse.empty.status",
  "HttpServerResponse.formData.status",
  "HttpServerResponse.json.status",
  "HttpServerResponse.jsonUnsafe.status",
  "HttpServerResponse.raw.status",
  "HttpServerResponse.redirect.status",
  "HttpServerResponse.setStatus.status",
  "HttpServerResponse.stream.status",
  "HttpServerResponse.text.status",
  "HttpServerResponse.uint8Array.status",
  "HttpServerResponse.urlParams.status",
  "IpInterface.make.prefixLength",
  "IpInterface.makeUnsafe.prefixLength",
  "IpNetwork.fromAddress.prefixLength",
  "IpNetwork.fromAddressUnsafe.prefixLength",
  "IpNetwork.make.prefixLength",
  "IpNetwork.makeUnsafe.prefixLength",
  "MachineId.make.id",
  "Multipart.limitsServices.maxParts",
  "NetAddress.inetAddress.port",
  "NetAddress.inetAddressFromHostString.port",
  "NetAddress.inetAddressFromIpString.port",
  "NetAddress.inetAddressFromIpStringUnsafe.port",
  "NetAddress.inetAddressFromNativeUnsafe.port",
  "NetAddress.inetAddressUnsafe.port",
  "NetAddress.inetAddressV4.port",
  "NetAddress.inetAddressV6.port",
  "NetAddress.inetAddressV6.scopeId",
  "NodeDns.make.tries",
  "NodeSocket.fromDuplex.chunkSize",
  "RunnerAddress.make.port",
  "ShardId.make.id",
  "SharedMemory.make.length",
  "Undici.buildConnector.port",
  // Encoding / Crypto / Protobuf / SQL / EventLog / Logger
  "Hex.random.length",
  "JsonArray.decode.maxDepth",
  "JsonArray.decodeString.maxDepth",
  "Kdf.argon2id.parallelism",
  "Kdf.argon2id.passes",
  "Logger.toFile.mode",
  "PgProtocol.decodeSslResponse.byte",
  "PgTypes.array.elementOid",
  "PgTypes.arrayOidFor.elementOid",
  "PgTypes.decode.format",
  "PgTypes.decode.oid",
  "PgTypes.encode.oid",
  "PgTypes.register.oid",
  "PgTypes.unregister.oid",
  "ProtobufMessage.decode.maxDepth",
  "ProtobufMessage.encode.maxDepth",
  "ProtobufReader.fieldNumber.tag",
  "ProtobufReader.wireType.tag",
  "SecureRandom.randomBytesUnsafe.size",
  "SqlClient.TransactionConnection.clientId",
  "SqlEventLogServerUnencrypted.layerStorage.insertBatchSize",
  "SqlEventLogServerUnencrypted.makeStorage.insertBatchSize",
  "Tar.directory.gid",
  "Tar.directory.mode",
  "Tar.directory.uid",
  "Tar.file.gid",
  "Tar.file.mode",
  "Tar.file.uid",
  "Tar.fileStream.gid",
  "Tar.fileStream.mode",
  "Tar.fileStream.uid",
  "Tar.hardlink.gid",
  "Tar.hardlink.mode",
  "Tar.hardlink.uid",
  "Tar.symlink.gid",
  "Tar.symlink.mode",
  "Tar.symlink.uid",
  "Xml.decode.maxDepth",
  "Xml.decodeString.maxDepth",
  "Zip.directory.mode",
  "Zip.file.mode",
  "Zip.fileStream.mode",
])

// 3c-2. Phase 11 Round 2 (Opus F3): Curated strictly-integer data-record getter fields (`<Pkg>.<Handle>.<tsField>`).
// Emits `Int32` (or `Int32?`) via `@ffi.ffi_to_int32` instead of `Double`.
// Non-integral / unbounded / >2 GiB fields (`Dequeue::capacity`, timestamps, byte sizes, unsigned OIDs) stay `Double`.
export const INT32_RETURN_FIELD_TABLE = new Set([
  // State.Stats (Pool stats)
  "State.Stats.idle",
  "State.Stats.used",
  "State.Stats.pending",
  "State.Stats.min",
  "State.Stats.max",
  // Effect.DurationPartsOut
  "Effect.DurationPartsOut.days",
  "Effect.DurationPartsOut.hours",
  "Effect.DurationPartsOut.minutes",
  "Effect.DurationPartsOut.seconds",
  "Effect.DurationPartsOut.millis",
  "Effect.DurationPartsOut.nanos",
  // Data.PartsWithWeekday
  "Data.PartsWithWeekday.millisecond",
  "Data.PartsWithWeekday.second",
  "Data.PartsWithWeekday.minute",
  "Data.PartsWithWeekday.hour",
  "Data.PartsWithWeekday.day",
  "Data.PartsWithWeekday.weekDay",
  "Data.PartsWithWeekday.month",
  "Data.PartsWithWeekday.year",
  // Net & Cluster
  "Net.HostPort.port",
  "Net.IpInterface.prefixLength",
  "Net.IpNetwork.prefixLength",
  "Cluster.RunnerAddress.port",
  "Cluster.ShardId.id",
  "Cluster.Parts.machineId",
  "Cluster.Parts.sequence",
  // Http / FileSystem / Sql / Observe / Crypto / Chat
  "Http.HttpServerResponse.status",
  "FileSystem.FileInfo.mode",
  "SqlPg.SqlPgResult.rowCount",
  "SqlClickhouse.InsertResult.httpStatusCode",
  "SqlSqliteNode.BackupMetadata.totalPages",
  "SqlSqliteNode.BackupMetadata.remainingPages",
  "Observe.Resource.droppedAttributesCount",
  "Crypto.Argon2id.memory",
  "Crypto.Argon2id.passes",
  "Crypto.Argon2id.parallelism",
  "Crypto.Pbkdf2.iterations",
  "Crypto.RsaOaep.modulusLength",
  "Crypto.RsaPkcs1v15.modulusLength",
  "Crypto.RsaPss.modulusLength",
  "Crypto.RsaPss.saltLength",
  "Chat.TextInput.minLength",
  "Chat.TextInput.maxLength",
])

// 3d. Phase 9D (Q3): Curated shared enums keyed by sorted canonical TS union members.
export const CURATED_ENUM_UNIONS = {
  '"inherit"|"unbounded"|number': {
    pkg: "Effect",
    mbtType: "Concurrency",
    toJs: (expr, pfx) =>
      `match ${expr} { ${pfx}Concurrency::Bounded(_cn) => @ffi.js(_cn); ${pfx}Concurrency::Unbounded => @ffi.js("unbounded"); ${pfx}Concurrency::Inherit => @ffi.js("inherit") }`,
    fromJs: (expr, pfx) =>
      `match ${pfx}Concurrency::from_string((${expr}).cast()) { Some(_cv) => _cv; None => ${pfx}Concurrency::Bounded(@ffi.ffi_to_int32(${expr})) }`,
  },
  '"All"|"Debug"|"Error"|"Fatal"|"Info"|"None"|"Trace"|"Warn"': {
    pkg: "Effect",
    mbtType: "LogLevel",
    toJs: (expr) => `@ffi.js(${expr}.to_string())`,
    fromJs: (expr, pfx) =>
      `${pfx}LogLevel::from_string((${expr}).cast()).unwrap_or(${pfx}LogLevel::Info)`,
  },
  '"dropping"|"sliding"|"suspend"': {
    pkg: "Effect",
    mbtType: "BackpressureStrategy",
    toJs: (expr) => `@ffi.js(${expr}.to_string())`,
    fromJs: (expr, pfx) =>
      `${pfx}BackpressureStrategy::from_string((${expr}).cast()).unwrap_or(${pfx}BackpressureStrategy::Suspend)`,
  },
  '"lax"|"none"|"strict"': {
    pkg: "Http",
    mbtType: "SameSite",
    toJs: (expr) => `@ffi.js(${expr}.to_string())`,
    fromJs: (expr, pfx) =>
      `${pfx}SameSite::from_string((${expr}).cast()).unwrap_or(${pfx}SameSite::Lax)`,
  },
  '"high"|"low"|"medium"': {
    pkg: "Http",
    mbtType: "CookiePriority",
    toJs: (expr) => `@ffi.js(${expr}.to_string())`,
    fromJs: (expr, pfx) =>
      `${pfx}CookiePriority::from_string((${expr}).cast()).unwrap_or(${pfx}CookiePriority::Medium)`,
  },
}

export const CURATED_ENUM_ALIASES = {
  Concurrency: '"inherit"|"unbounded"|number',
  LogLevel: '"All"|"Debug"|"Error"|"Fatal"|"Info"|"None"|"Trace"|"Warn"',
  BackpressureStrategy: '"dropping"|"sliding"|"suspend"',
  SameSite: '"lax"|"none"|"strict"',
  CookiePriority: '"high"|"low"|"medium"',
}

// 4. All 61 MoonBit package names (used by check-inference, api-snapshot, check-parity)
export const ALL_MBT_PACKAGES = [
  // Core 34
  "Effect",
  "Schema",
  "Schedule",
  "State",
  "Stream",
  "Atom",
  "Config",
  "Observe",
  "FileSystem",
  "Path",
  "Process",
  "Persistence",
  "Http",
  "Rpc",
  "HttpApi",
  "Sql",
  "Ai",
  "Mcp",
  "Cli",
  "Workflow",
  "EventLog",
  "Cluster",
  "Encoding",
  "Crypto",
  "Jose",
  "Socket",
  "GraphQL",
  "Protobuf",
  "Data",
  "Testing",
  "DevTools",
  "Providers",
  "Async",
  "Interop",
  // 3 effect/* subpath domains added in Phase 5
  "Chat",
  "Net",
  "Workers",
  // 24 @effect/* packages
  "PlatformNode",
  "PlatformBun",
  "PlatformBrowser",
  "OpenTelemetry",
  "SqlPg",
  "SqlMysql2",
  "SqlMssql",
  "SqlClickhouse",
  "SqlLibsql",
  "SqlD1",
  "SqlSqliteNode",
  "SqlSqliteBun",
  "SqlSqliteWasm",
  "SqlSqliteDo",
  "SqlSqliteRn",
  "AiOpenai",
  "AiOpenaiCompat",
  "AiAnthropic",
  "AiOpenrouter",
  "AiBedrock",
  "Vitest",
  "AtomReact",
  "AtomSolid",
  "AtomVue",
]

export function resolveEffectModuleInfo(spec) {
  if (Object.hasOwn(EFFECT_MODULE_MAP, spec)) return { ...EFFECT_MODULE_MAP[spec] }
  for (const [pat, info] of Object.entries(EFFECT_MODULE_MAP)) {
    if (pat.endsWith("/*")) {
      const prefix = pat.slice(0, -1)
      if (spec.startsWith(prefix)) {
        return { pkg: info.pkg, mbtTypes: [spec.split("/").pop()] }
      }
    }
  }
  return undefined
}

export function resolveExpandedEffectPkg(spec) {
  return resolveEffectModuleInfo(spec)?.pkg
}

// Explicit semantic mappings where MoonBit uses an idiomatic name rather than 1:1 snake_case.
// Shared between scripts/stamp-handwritten-docs.mjs and scripts/check-parity.mjs.
export const SEMANTIC_EQUIV = {
  "effect/Effect": {
    try: "attempt",
    suspend: "defer_",
    catch: "Effect::catch_",
    as: "Effect::as_",
    asVoid: ["Effect::as_unit", "Effect::ignore"],
    void: "unit",
    provide: ["Effect::provide_layer", "Effect::provide_one"],
    provideService: ["Effect::provide_service", "Effect::provide_one"],
    forkChild: "Effect::fork",
    timeoutOption: ["timeout", "Effect::timeout"],
    fromNullishOr: "from_option",
    succeedNone: "succeed",
    succeedSome: "succeed",
    promise: "@Async.from_async",
    tryPromise: "@Async.from_async",
    callback: "@Async.from_async",
    runPromise: "@Async.wait",
    runPromiseExit: "@Async.wait",
    annotateCurrentSpan: "@Observe.annotate_current_span",
    annotateLogs: "@Observe.annotate_logs",
    withSpan: "@Observe.with_span",
    withLogSpan: "@Observe.with_log_span",
    withTracer: "@Observe.with_tracer",
    log: "@Observe.log",
    logDebug: "@Observe.log_debug",
    logInfo: "@Observe.log_info",
    logWarning: "@Observe.log_warn",
    logError: "@Observe.log_error",
    logFatal: "@Observe.log_fatal",
    logTrace: "@Observe.log_trace",
    retry: ["Effect::retry_n", "@Schedule.retry", "@Schedule.retry_times"],
    repeat: ["Effect::repeat_n", "@Schedule.repeat"],
    match: "Effect::match_",
    fromOption: ["from_option", "from_some"],
    gen: ["gen", "option_gen", "result_gen"],
  },
  "effect/Layer": {
    mergeAll: ["Layer::merge2", "Layer::merge3", "Layer::merge4", "Layer::merge5"],
    merge: "Layer::merge2",
    unwrap: ["Layer::unwrap", "Layer::unsafe_from_promise"],
    catch: ["Layer::catch_", "Layer::map_error"],
    makeMemoMap: "MemoMap::make",
    makeMemoMapUnsafe: "MemoMap::make_unsafe",
    forkMemoMap: "MemoMap::fork",
  },
  "effect/Scope": {
    addFinalizer: "add_finalizer",
    use: ["scoped", "Effect::scoped"],
  },
  "effect/Exit": {
    succeed: ["Exit::succeed", "Exit::Success"],
    fail: ["Exit::fail", "Exit::Failure"],
    failCause: ["Exit::fail_cause", "Exit::Failure"],
    die: ["Exit::die", "Cause::Die"],
    interrupt: "Cause::Interrupt",
    match: "Exit::match_",
  },
  "effect/Cause": {
    fail: "Cause::Fail",
    die: "Cause::Die",
    interrupt: "Cause::Interrupt",
    findErrorOption: "Cause::failure_option",
    findDefect: "Cause::die_option",
    hasFails: "Cause::is_fail",
    hasDies: "Cause::is_die",
    hasInterrupts: "Cause::is_interrupted",
  },
  "effect/Context": {
    Service: "ServiceTag",
    Reference: "ReferenceTag",
  },
  "effect/ManagedRuntime": {
    dispose: "@Async.dispose",
    runPromise: "@Async.wait_on",
  },
  "effect/Duration": {
    fromInput: ["Duration::parse", "ToDuration"],
    fromInputUnsafe: "ToDuration",
    sum: "Duration::add",
    isLessThan: "Duration::compare_to",
    isZero: "Duration::is_zero",
    isFinite: "Duration::is_finite",
  },
  "effect/Schema": {
    String: "string",
    Number: "number",
    Int: "int",
    Boolean: "bool",
    Unknown: "unknown",
    Literal: "literal",
    Literals: "literals",
    NonEmptyString: "non_empty",
    Finite: "between",
    Trimmed: "trimmed",
    Array: ["array", "array_of"],
    NullOr: "nullable",
    Struct: ["struct1", "struct2", "struct12"],
    Union: ["tagged_union", "variant0", "variant1"],
    TaggedUnion: "tagged_union",
    Tuple: ["tuple2", "tuple3", "tuple4"],
    Record: "record_map",
    Json: "json",
    Uint8ArrayFromBase64: "bytes_base64",
    Uint8ArrayFromHex: "bytes_hex",
    fromJsonString: ["from_json_string", "Schema::decode_json", "Schema::encode_json"],
    is: "Schema::is_valid",
    decodeUnknownSync: ["Schema::decode_sync", "Schema::decode_unknown_sync", "Schema::decode_json_sync", "Schema::decode_json_value_sync"],
    encodeUnknownSync: ["Schema::encode_sync", "Schema::encode_json_sync", "Schema::encode_json_value_sync"],
    decodeUnknownOption: "Schema::decode_option",
    decodeUnknownEffect: ["Schema::decode", "Schema::decode_unknown", "Schema::decode_json", "Schema::decode_json_value"],
    encodeUnknownEffect: ["Schema::encode", "Schema::encode_json", "Schema::encode_json_value"],
    toJsonSchemaDocument: "Schema::to_json_schema",
    makeFilter: "Schema::filter",
    decodeTo: "Schema::transform",
    optional: ["optional_field", "optional_slot"],
  },
  "effect/Schedule": {
    max: "Schedule::both",
    min: "Schedule::either",
    while: ["Schedule::while_input", "Schedule::while_output"],
  },
  "effect/Sink": {
    collect: "Sink::collect_all",
    sum: "Sink::sum_int",
  },
  "effect/Deferred": {
    await: "Deferred::wait",
    isDone: "Deferred::is_done",
  },
  "effect/Latch": {
    await: "Latch::wait",
  },
  "effect/reactivity/Atom": {
    make: ["state", "derived", "effect"],
    readable: "derived",
    kvs: "@Persistence.kvs_atom",
  },
  "effect/reactivity/AtomRegistry": {
    AtomRegistry: "Registry",
    layer: "registry_layer",
    layerOptions: "registry_layer",
  },
  "effect/reactivity/Reactivity": {
    layer: "@EventLog.EventGroup::memory_layer_async",
  },
  "effect/Config": {
    Boolean: "bool",
    Finite: "finite",
    Int: "int",
    Literal: "literal",
    Literals: "literals",
    NonEmptyString: "non_empty_string",
    Number: "number",
    Port: "port",
    String: "string",
    all: ["zip2", "zip3"],
    schema: "from_schema",
  },
  "effect/ConfigProvider": {
    fromDotEnvContents: "ConfigProvider::from_dotenv_contents",
    fromEnvRecord: "ConfigProvider::from_map",
    fromUnknown: "ConfigProvider::from_json",
  },
  "effect/Clock": {
    clockWith: "with_clock",
    monotonicTimeNanos: "monotonic_millis",
  },
  "effect/Metric": {
    State: "HistogramState",
    counter: "Counter::make",
    gauge: "Gauge::make",
    histogram: "Histogram::make",
    frequency: "Frequency::make",
  },
  "effect/observability/PrometheusMetrics": {
    format: "prometheus_format",
  },
  "effect/observability/Otlp": {
    layerJson: "otlp_json_layer",
  },
  "effect/testing/TestClock": {
    adjust: "test_clock_adjust",
    layer: "test_clock_layer",
    setTime: "test_clock_set_time",
    withLive: "with_live_clock",
  },
  "effect/persistence/KeyValueStore": {
    isEmpty: "KeyValueStore::is_empty",
    layerMemory: "KeyValueStore::memory_layer",
    layerFileSystem: "KeyValueStore::file_system_layer",
  },
  "effect/persistence/CircuitBreaker": {
    consecutive: "TripPolicy::consecutive",
    rate: "TripPolicy::rate",
    layerStoreMemory: "CircuitBreaker::memory_store_layer",
  },
  "effect/persistence/RateLimiter": {
    layerStoreMemory: "RateLimiter::memory_layer_async",
    layer: "RateLimiter::memory_layer_async",
  },
  "effect/http/FetchHttpClient": {
    layer: "fetch_layer_async",
  },
  "effect/http/Headers": {
    fromRecordUnsafe: "Headers::from_map",
  },
  "effect/http/UrlParams": {
    fromInput: "UrlParams::from_map",
    toString: "UrlParams::to_query_string",
  },
  "effect/http/HttpClientRequest": {
    delete: "HttpClientRequest::del",
    method: "HttpClientRequest::method_",
    bodyUint8Array: "HttpClientRequest::body_bytes",
    schemaBodyJson: "HttpClientRequest::body_json_schema",
  },
  "effect/http/HttpClientResponse": {
    schemaBodyJson: "HttpClientResponse::json_schema",
    fromWeb: "HttpClientResponse::mock",
  },
  "effect/http/HttpRouter": {
    toWebHandler: "HttpApi::to_web_client",
  },
  "effect/http/HttpServer": {
    layerServices: "HttpApi::to_web_client",
  },
  "effect/http-api/HttpApiEndpoint": {
    delete: "Endpoint::del",
    params: "Endpoint::with_params",
    query: "Endpoint::with_query",
    payload: "Endpoint::with_payload",
    error: "Endpoint::with_error",
  },
  "effect/http-api/HttpApiBuilder": {
    group: "HttpApi::group_layer",
    layer: "HttpApi::to_web_client",
  },
  "effect/http-api/OpenApi": {
    fromApi: "HttpApi::to_openapi_json",
  },
  "effect/rpc/RpcClient": {
    layerProtocolHttp: "http_protocol_layer_async",
  },
  "effect/rpc/RpcSchema": {
    Stream: "RpcStream::make",
  },
  "effect/rpc/RpcSerialization": {
    layerNdjson: "http_protocol_layer_async",
  },
  "effect/rpc/RpcTest": {
    makeClient: "RpcClient::make_test",
  },
  "effect/sql/SqlClient": {
    BeginTransaction: "with_begin_transaction",
    makeWithTransaction: ["SqlClient::with_transaction", "SqlClient::with_transaction_widen"],
  },
  "effect/sql/SqlSchema": {
    findAll: "find_all",
    findOneOption: "find_one_option",
    void: "execute_schema",
  },
  "effect/sql/Migrator": {
    fromRecord: "run_migrations",
  },
  "effect/ai/Prompt": {
    systemMessage: "Prompt::system",
    userMessage: "Prompt::user",
    assistantMessage: "Prompt::assistant",
    textPart: "Prompt::from_text",
  },
  "effect/ai/McpServer": {
    toolkit: "toolkit_layer",
    resource: "resource_layer",
  },
  "effect/ai/McpClient": {
    listTools: "McpClient::list_tool_names",
    callTool: "McpClient::call_tool_text",
    listResources: "McpClient::list_resource_uris",
    readResource: "McpClient::read_resource_text",
  },
  "effect/ai/McpProtocol": {
    v2025_11_25: "make_test_client",
  },
  "effect/ai/McpTest": {
    makeClient: "make_test_client",
  },
  "effect/cli/Flag": {
    Boolean: "Flag::bool",
    Int: "Flag::int",
    String: "Flag::string",
  },
  "effect/cli/Argument": {
    Int: "Argument::int",
    String: "Argument::string",
  },
  "effect/cli/Command": {
    make: ["Command::make0", "Command::make1", "Command::make2", "Command::make3"],
    runWith: "Command::run_with_args",
  },
  "effect/workflow/Activity": {
    make: ["run_activity", "run_activity_infallible"],
    execute: ["run_activity", "run_activity_infallible"],
  },
  "effect/workflow/DurableClock": {
    sleep: "durable_sleep",
  },
  "effect/workflow/DurableDeferred": {
    await: "DurableDeferred::wait",
  },
  "effect/workflow/WorkflowEngine": {
    layerMemory: "WorkflowEngine::memory_layer_async",
    execute: ["Workflow::execute", "Workflow::execute_infallible"],
  },
  "effect/eventlog/EventJournal": {
    layerMemory: "EventGroup::memory_layer_async",
  },
  "effect/eventlog/EventLog": {
    layer: "EventGroup::memory_layer_async",
    schema: "EventGroup::memory_layer_async",
    group: "EventGroup::memory_layer_async",
    Identity: "EventGroup::memory_layer_async",
    makeIdentity: "EventGroup::memory_layer_async",
    write: ["EventGroup::write", "EventGroup::write_infallible"],
  },
  "effect/eventlog/EventLogEncryption": {
    layerSubtle: "EventGroup::memory_layer_async",
  },
  "effect/cluster/Entity": {
    fromRpcGroup: "Entity::from_rpc_group",
    makeTestClient: "Entity::make_test_client",
    toLayer: ["Entity::stateless_layer", "Entity::stateful_layer"],
  },
  "effect/cluster/ShardingConfig": {
    layer: "test_runner_layer_async",
  },
  "effect/cluster/TestRunner": {
    layer: "test_runner_layer_async",
  },
  "effect/encoding/Base64": {
    encode: ["base64_encode", "base64_encode_string"],
    decode: "base64_decode",
    decodeString: "base64_decode_string",
  },
  "effect/encoding/Base64Url": {
    encode: ["base64url_encode", "base64url_encode_string"],
    decode: "base64url_decode",
    decodeString: "base64url_decode_string",
  },
  "effect/encoding/Hex": {
    encode: "hex_encode",
    decode: "hex_decode",
  },
  "effect/encoding/Toml": {
    parse: ["parse_toml", "decode_toml"],
  },
  "effect/encoding/Yaml": {
    parse: ["parse_yaml", "decode_yaml"],
  },
  "effect/encoding/Ini": {
    parse: ["parse_ini", "decode_ini"],
  },
  "effect/encoding/Json5": {
    parse: ["parse_json5", "decode_json5"],
  },
  "effect/encoding/Jsonc": {
    parse: ["parse_jsonc", "decode_jsonc"],
  },
  "effect/encoding/Csv": {
    decodeString: "csv_decode_rows",
    decodeSchemaString: "csv_decode_schema",
    encodeString: "csv_encode_rows",
    encodeSchemaString: "csv_encode_schema",
  },
  "effect/encoding/Ndjson": {
    decodeSchemaString: "ndjson_decode",
    encodeSchemaString: "ndjson_encode",
  },
  "effect/encoding/Sse": {
    Event: "SseEvent",
    makeParser: "parse_sse",
  },
  "effect/crypto/Digest": {
    layerWebCrypto: "web_crypto_layer_async",
    digest: "sha256_bytes",
    digestHex: ["sha256_hex", "sha512_hex"],
    sha256: ["sha256_bytes", "sha256_hex"],
    sha512: "sha512_hex",
  },
  "effect/crypto/Mac": {
    layerWebCrypto: "web_crypto_layer_async",
    hmacSha256: "hmac_sha256_generate_key",
    generateKey: "hmac_sha256_generate_key",
    sign: "hmac_sign",
    verify: "hmac_verify",
  },
  "effect/crypto/Aead": {
    layerWebCrypto: "web_crypto_layer_async",
    aes256Gcm: "aes256_gcm_generate_key",
    generateKey: "aes256_gcm_generate_key",
    encrypt: "aes256_gcm_encrypt",
    decrypt: "aes256_gcm_decrypt",
  },
  "effect/crypto/Signature": {
    layerWebCrypto: "web_crypto_layer_async",
  },
  "effect/crypto/SecureRandom": {
    layerWebCrypto: "web_crypto_layer_async",
  },
  "effect/jose/Jwk": {
    generateSecret: "generate_hs256_key",
    importSecret: "import_hs256_secret",
  },
  "effect/jose/Jwt": {
    sign: "jwt_sign",
    verify: "jwt_verify",
  },
  "effect/socket/Socket": {
    fromTransformStream: "Socket::mock_duplex",
    layerWebSocket: "websocket_layer",
    layerWebSocketConstructorGlobal: "global_websocket_constructor_layer_async",
  },
  "effect/graphql/GraphQLClientError": {
    GraphQLClientError: "GraphQLError",
  },
  "effect/graphql/GraphQLProtocol": {
    layerHttp: "http_protocol_layer",
    layerWebSocket: "websocket_protocol_layer",
  },
  "effect/protobuf/ProtobufDescriptor": {
    fromFileDescriptorSet: "DescriptorRegistry::from_descriptor_set",
    make: "DescriptorRegistry::from_file_json",
  },
  "effect/protobuf/ProtobufMessage": {
    encode: ["ProtobufMessage::encode_schema", "ProtobufMessage::encode_json", "ProtobufMessage::encode_unknown"],
    decode: ["ProtobufMessage::decode_schema", "ProtobufMessage::decode_json", "ProtobufMessage::decode_unknown"],
  },
  "effect/JsonPatch": {
    get: ["json_diff", "JsonPatch::diff_schema"],
    apply: ["JsonPatch::apply_json", "JsonPatch::apply_schema"],
  },
  "effect/JsonPointer": {
    escapeToken: "json_pointer_escape",
    unescapeToken: "json_pointer_unescape",
    formatUriFragment: "json_pointer_format",
    parseUriFragment: "json_pointer_parse",
  },
  "effect/Cron": {
    match: "Cron::matches_millis",
    next: "Cron::next_millis",
  },
  "effect/SemVer": {
    Order: "SemVer::compare_to",
  },
  "effect/DateTime": {
    make: "Utc::from_iso",
    add: "Utc::add_millis",
    setZone: "Utc::to_zoned",
    formatIsoDateUtc: "Utc::format_iso_date",
    formatIsoZoned: "Zoned::format_iso",
    zoneMakeNamed: "TimeZone::named",
    zoneToString: "TimeZone::to_string",
  },
  "effect/Arbitrary": {
    Constant: "Arbitrary::constant",
    schema: "Arbitrary::from_schema",
    sampleEffect: "Arbitrary::sample",
    checkEffect: ["Arbitrary::check", "Arbitrary::check_pure"],
    formatCheckFailure: "Arbitrary::find_counterexample",
  },
  "effect/Console": {
    Console: ["console_log", "console_info", "console_warn", "console_error"],
    log: "console_log",
    info: "console_info",
    warn: "console_warn",
    error: "console_error",
  },
  "effect/testing/TestConsole": {
    testConsoleWith: "with_test_console",
    layer: "test_console_layer_async",
  },
  "effect/devtools/DevTools": {
    layerWebSocket: "devtools_websocket_layer",
    layerSocket: "devtools_socket_layer_async",
  },
  "effect/Stdio": {
    layerTest: "Stdio::test_layer",
  },
}

// 6. Upstream-keyed suppression & rename registries (Opus Q7 #2/#3, Stage 10B-2).
// Always keyed by canonical upstream TS ref (`<modSpec>.<export>`), NEVER by generated MoonBit name.
export const SUPPRESSED_UPSTREAM = new Set([
  // Cross-package hand-written combinator (`Schedule/combinators.mbt`; `Effect` cannot import `Schedule`)
  "effect/Effect.retryOrElse",
  // Pull-style `Done<...>` error-channel exports (cannot be safely widened to a free polymorphic `E`)
  "effect/Cause.done",
  "effect/Take.toPull",
  "@effect/platform-node/NodeSink.pullIntoWritable",
  "@effect/platform-node-shared/NodeSink.pullIntoWritable",
  "@effect/platform-bun/BunSink.pullIntoWritable",
  // Redundant twins of hand-written overlays (Stage 10B-2 & Phase 11B.1)
  "effect/Effect.succeed",
  "effect/Effect.scoped",
  "effect/reactivity/AtomRegistry.layer",
  "effect/Semaphore.withPermit",
  "effect/Stream.filterMap",
  "effect/ai/Toolkit.PreliminaryBuffer",
])

// Normalized structured rename registry (Phase 11B.1):
//   { kind: "fn", name }                    -> package-level free function
//   { kind: "method", type, name }          -> method `Type::name` (also supports `<spec>.<Svc>.<member>` keys)
export const RENAMED_UPSTREAM = {
  "effect/Effect.timeout": { kind: "method", type: "Effect", name: "timeout_or_fail" },
  "effect/Effect.addFinalizer": { kind: "fn", name: "add_finalizer_exit" },
  "effect/encoding/Csv.decodeSchema": { kind: "fn", name: "csv_decode_schema_channel" },
  "effect/encoding/Csv.encodeSchema": { kind: "fn", name: "csv_encode_schema_channel" },
  "effect/encoding/Ndjson.encode": { kind: "fn", name: "ndjson_encode_bytes" },
  "effect/encoding/Ndjson.decode": { kind: "fn", name: "ndjson_decode_bytes" },
  "effect/http-api/HttpApiSchema.withHeaders": { kind: "fn", name: "schema_with_headers_value" },
  "effect/Schema.make": { kind: "fn", name: "from_ast" },
  "effect/Schema.TaggedUnion": { kind: "fn", name: "tagged_union_cases" },
  // Align KeyValueStore byte methods with hand-written `KeyValueStore::set_bytes`
  "effect/persistence/KeyValueStore.KeyValueStore.getUint8Array": { kind: "method", type: "KeyValueStore", name: "get_bytes" },
  "effect/persistence/KeyValueStore.KeyValueStore.modifyUint8Array": { kind: "method", type: "KeyValueStore", name: "modify_bytes" },
}

// Verify an `- **Upstream**: \`ref\`` string against tsrs IR.
// Supports `<spec>.<export>` and `<spec>.<Interface>.<member>` (including nested `@effect/*` specs).
export function resolveUpstreamTarget(ir, refStr) {
  if (!refStr || !ir?.modules) return undefined
  const clean = refStr.trim()
  const parts = clean.split(".")
  // Split into (modSpec, exportName, optionalMember) handling package names with '/' (e.g. "effect/Effect.sleep" or "@effect/sql-pg/PgClient.PgClient.listen")
  for (let cut = parts.length - 1; cut >= 1; cut--) {
    const spec = parts.slice(0, cut).join(".")
    const mod = ir.modules[spec]
    if (!mod) continue
    const rest = parts.slice(cut)
    if (rest.length === 1) {
      const expName = rest[0]
      const exp = (mod.exports ?? []).find((e) => e.name === expName)
      if (exp) {
        return {
          spec,
          exportName: expName,
          exp,
          apiUrl: exp.apiUrl ?? `${mod.apiBaseUrl}#${expName}`,
          sourceUrl: exp.sourceUrl ?? mod.sourceBaseUrl,
        }
      }
      if ((mod.runtimeExports ?? []).includes(expName) || Object.hasOwn(mod.interfaces ?? {}, expName)) {
        return {
          spec,
          exportName: expName,
          exp: undefined,
          apiUrl: `${mod.apiBaseUrl}#${expName}`,
          sourceUrl: mod.sourceBaseUrl,
        }
      }
    } else if (rest.length >= 2) {
      const ifaceName = rest[0]
      const memName = rest.slice(1).join(".")
      const svcExp = (mod.exports ?? []).find((e) => e.name === ifaceName && e.kind === "service")
      const svcMem = svcExp?.methods?.find((m) => m.name === memName)
      const ifaceMem = mod.interfaces?.[ifaceName]?.find((m) => m.name === memName)
      const mem = svcMem ?? ifaceMem
      if (mem) {
        return {
          spec,
          exportName: ifaceName,
          memberName: memName,
          exp: mem,
          apiUrl: svcExp?.apiUrl ?? `${mod.apiBaseUrl}#${ifaceName}`,
          sourceUrl:
            mod.sourceBaseUrl && mem.sourceLine
              ? `${mod.sourceBaseUrl}#L${mem.sourceLine}`
              : svcExp?.sourceUrl ?? mod.sourceBaseUrl,
        }
      }
    }
  }
  return undefined
}