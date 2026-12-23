// The shape of src/generated/api.json, which `dart run docs_api:api` writes
// (tool/docs_api). Change the two together.

/**
 * Code or type text. A part with `ref` links to the symbol or member of that
 * id, one with `url` to another package's docs. Joined, the texts are the
 * code as it reads, line breaks included.
 */
export type Inline = string | { text: string; ref?: string; url?: string };

export interface Api {
  /** The commit the API was read at. */
  commit: string;
  /** The Flutter version it was resolved with, such as `3.50.3`. */
  flutter: string;
  packages: Package[];
  /** Every public symbol by id: `<declaring package>/<Name>`. */
  symbols: Record<string, ApiSymbol>;
}

export interface Package {
  name: string;
  version: string;
  description: string;
  libraries: Library[];
}

export interface Library {
  /** Such as `package:apple_liquid_glass/motion/input.dart`. */
  uri: string;
  /** Such as `motion/input`. */
  name: string;
  doc: string;
  /** The ids of what it exports, other documented packages' included. */
  exports: string[];
  /** What it exports of packages the site does not document. */
  reexports?: { name: string; url?: string }[];
}

export type SymbolKind =
  | 'class'
  | 'enum'
  | 'mixin'
  | 'extension'
  | 'extension type'
  | 'typedef'
  | 'function'
  | 'variable'
  | 'getter';

export type SymbolCategory =
  | 'widget'
  | 'state'
  | 'style'
  | 'theme'
  | 'route'
  | 'render object'
  | 'layer'
  | 'painter'
  | 'shape'
  | 'scroll physics'
  | 'intent'
  | 'animation'
  | 'symbol effect'
  | 'interaction'
  | 'input'
  | 'event'
  | 'settings'
  | 'error'
  | 'controller'
  | 'details'
  | 'metrics'
  | 'renderer'
  | 'listenable'
  | 'namespace'
  | 'motion law'
  | 'value'
  | 'enum'
  | 'extension'
  | 'typedef'
  | 'builder'
  | 'callback'
  | 'function'
  | 'constant'
  | 'debug';

export type Annotation =
  | 'immutable'
  | 'protected'
  | 'mustCallSuper'
  | 'nonVirtual'
  | 'experimental'
  | 'visibleForTesting'
  | 'visibleForOverriding';

export interface Source {
  /** Relative to the root of the repository. */
  path: string;
  line: number;
}

/**
 * What every documented declaration carries. `doc` and `summary` (its first
 * paragraph) are Markdown whose links to the API are `[text](api:<id>)`, the
 * id's spaces written `%20`; an empty string means no doc.
 */
interface Documented {
  doc: string;
  summary: string;
  annotations?: Annotation[];
  /** The deprecation message; an empty string for one without a message. */
  deprecated?: string;
  source: Source;
}

export interface ApiSymbol extends Documented {
  id: string;
  name: string;
  /** The package that declares it. */
  package: string;
  kind: SymbolKind;
  /** The uris of the libraries that export it. */
  libraries: string[];
  /** The uri of the most specific library that exports it. */
  home: string;
  /** Such as `sealed`, `final`; for a variable `const`. */
  modifiers: string[];
  /** Angle brackets included. */
  typeParameters?: Inline[];
  extends?: Inline[];
  /** The superclasses, nearest first, without Object. */
  superclasses: Inline[][];
  implements?: Inline[][];
  mixins?: Inline[][];
  /** A mixin's superclass constraints, or the type an extension extends. */
  on?: Inline[][];
  /** The public symbols that extend, implement or mix it in. */
  subtypes: string[];
  category: SymbolCategory;
  isWidget: boolean;
  /** The declaration line, over several lines past 80 columns. */
  signature: Inline[];
  /** The setter of a top-level getter that has one. */
  setter?: Inline[];
  /** The initializer of a variable, if under 600 characters. */
  value?: string;
  /** A function's parameters, or those of a typedef's function type. */
  params?: Param[];
  returns?: Inline[];
  constructors: Constructor[];
  /** An enum's values, in order. */
  values?: Member[];
  /** The public members declared here, statics included, in source order. */
  members: Member[];
  inherited: Inherited[];
}

/** What a class inherits from one supertype and nothing nearer declares. */
export interface Inherited {
  /** The supertype's id, or the name of one of another package. */
  from: string;
  /** The docs of a supertype of another package, listed without members. */
  url?: string;
  members: {
    name: string;
    kind: Member['kind'];
    ref?: string;
    summary: string;
  }[];
}

export interface Constructor extends Documented {
  /** `new` for an unnamed one. */
  name: string;
  /**
   * `<symbol id>#<name>`, or `<symbol id>#new.<name>` where the class has a
   * member of the same name.
   */
  id: string;
  const: boolean;
  factory: boolean;
  signature: Inline[];
  params: Param[];
}

export interface Param {
  name: string;
  type: Inline[];
  required: boolean;
  named: boolean;
  /** The source of its default value. */
  default?: string;
  /** Its own doc, or else that of the field or parameter it stands for. */
  doc: string;
  /**
   * Without a `doc`, the sentences of the function's own doc that name the
   * parameter.
   */
  mention?: string;
  /** The id or address of the field it sets. */
  from?: string;
  deprecated?: string;
}

export interface Member extends Documented {
  name: string;
  /** `<symbol id>#<name>`, an operator's `<symbol id>#operator ==`. */
  id: string;
  kind: 'field' | 'getter' | 'setter' | 'method' | 'operator' | 'value';
  static: boolean;
  /** Among `abstract`, `late`, `const` and `final`. */
  modifiers: string[];
  /** The declaration, over several lines past 80 columns. */
  signature: Inline[];
  /** The setter beside a getter that has one. */
  setter?: Inline[];
  params?: Param[];
  /** What a method returns, or the type of a field or getter. */
  returns?: Inline[];
  /** A constant's initializer, if under 600 characters, or the arguments of
   * an enum value. */
  value?: string;
  /** Whether `doc` is that of the member it overrides. */
  docInherited?: boolean;
  /** The id or address of the member it overrides. */
  overrides?: string;
}
