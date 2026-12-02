---@mod rocq-tools.docs.data keyword documentation
---
---@brief [[
---What K shows for Rocq keywords, tactics and commands.
---
---Written from the Rocq reference manual.
---@brief ]]

---@class rocq-tools.KeywordDoc
---@field kind 'tactic'|'command'|'term'|'attribute'|'tactical'
---@field syntax string one or more lines of grammar, manual style
---@field summary string one sentence: what it does
---@field details? string a few short sentences: how it behaves, common variants, gotchas
---@field example string a small complete snippet that compiles
---@field url string deep link into the reference manual

---@type table<string, rocq-tools.KeywordDoc>
return {
  ['Definition'] = {
    kind = 'command',
    syntax = 'Definition ident binders : type := term.\nDefinition ident binders : type.',
    summary = 'Defines a constant from a term, or from a proof built in proof mode.',
    details = 'The type can usually be left out. With no body it starts proof mode and you end with `Defined` to keep the body transparent.',
    example = [[
Definition double (n : nat) : nat := n + n.

Check double 4.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/definitions.html#coq:cmd.Definition',
  },
  ['Example'] = {
    kind = 'command',
    syntax = 'Example ident binders : type := term.',
    summary = 'Same as `Definition`.',
    details = 'Used for small illustrative definitions.',
    example = [[
Example three : nat := 3.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/definitions.html#coq:cmd.Example',
  },
  ['Let'] = {
    kind = 'command',
    syntax = 'Let ident binders : type := term.',
    summary = 'A definition local to the current section.',
    details = 'It disappears at `End`, and uses are expanded.',
    example = [[
Section Demo.
  Let k := 10.
  Definition add_k (n : nat) := n + k.
End Demo.

Print add_k.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/sections.html#coq:cmd.Let',
  },
  ['Fixpoint'] = {
    kind = 'command',
    syntax = 'Fixpoint ident binders {struct ident} : type := term\n  with ident binders : type := term.',
    summary = 'Defines a recursive function.',
    details = 'Recursion must be structural on one argument. Rocq checks the recursive calls are on smaller subterms. The `{struct x}` annotation picks the decreasing argument and is usually inferred. Use `with` for mutual recursion.',
    example = [[
Fixpoint sum_to (n : nat) : nat :=
  match n with
  | 0 => 0
  | S k => n + sum_to k
  end.

Compute sum_to 10.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/inductive.html#coq:cmd.Fixpoint',
  },
  ['CoFixpoint'] = {
    kind = 'command',
    syntax = 'CoFixpoint ident binders : type := term.',
    summary = 'Defines a corecursive value, such as an infinite stream.',
    details = 'Recursive calls must be guarded by a constructor.',
    example = [[
CoInductive stream (A : Type) : Type :=
  | Cons : A -> stream A -> stream A.

CoFixpoint repeat_forever {A : Type} (a : A) : stream A :=
  Cons A a (repeat_forever a).]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/coinductive.html#coq:cmd.CoFixpoint',
  },
  ['Inductive'] = {
    kind = 'command',
    syntax = 'Inductive ident binders : arity :=\n  | constructor : type\n  | ...\n  with ... .',
    summary = 'Declares an inductive type or family with its constructors.',
    details = 'Rocq generates the induction principles `_ind`, `_rect`, `_rec` and `_sind`. Constructors must be strictly positive. Parameters go before the colon, indices after.',
    example = [[
Inductive tree (A : Type) : Type :=
  | Leaf : tree A
  | Node : tree A -> A -> tree A -> tree A.

Check tree_ind.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/inductive.html#coq:cmd.Inductive',
  },
  ['CoInductive'] = {
    kind = 'command',
    syntax = 'CoInductive ident binders : arity :=\n  | constructor : type\n  | ... .',
    summary = 'Declares a coinductive type, whose values may be infinite.',
    details = 'No induction principle is generated. Values are built with `CoFixpoint` and taken apart with `match`.',
    example = [[
CoInductive colist (A : Type) : Type :=
  | CNil : colist A
  | CCons : A -> colist A -> colist A.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/coinductive.html#coq:cmd.CoInductive',
  },
  ['Variant'] = {
    kind = 'command',
    syntax = 'Variant ident binders : arity :=\n  | constructor : type\n  | ... .',
    summary = 'Declares a non-recursive inductive type.',
    details = 'No induction principle is generated, only case analysis.',
    example = [[
Variant color : Type :=
  | Red
  | Green
  | Blue.

Definition is_red (c : color) : bool :=
  match c with Red => true | _ => false end.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/variants.html#coq:cmd.Variant',
  },
  ['Record'] = {
    kind = 'command',
    syntax = 'Record ident binders : sort := ident { field : type ; ... }.',
    summary = 'Declares a type with one constructor and named fields.',
    details = 'Projections are defined for each field. Fields can depend on earlier ones. Fields declared with `:>` become coercions. Primitive projections are available with `#[projections(primitive)]`.',
    example = [[
Record point : Type := mk_point {
  px : nat;
  py : nat;
}.

Definition origin := mk_point 0 0.
Compute px origin.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/records.html#coq:cmd.Record',
  },
  ['Structure'] = {
    kind = 'command',
    syntax = 'Structure ident binders : sort := ident { field : type ; ... }.',
    summary = 'Synonym of `Record`.',
    example = [[
Structure monoid_data : Type := {
  carrier : Type;
  unit : carrier;
  op : carrier -> carrier -> carrier;
}.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/records.html#coq:cmd.Structure',
  },
  ['Class'] = {
    kind = 'command',
    syntax = 'Class ident binders : sort := { field : type ; ... }.',
    summary = 'Declares a type class.',
    details = 'It is a record whose instances are found by type class resolution. Fields can be marked with `:>` to make them superclasses. Declare instances with `Instance`.',
    example = [[
Class Default (A : Type) : Type := {
  default : A;
}.

Check @default.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/type-classes.html#coq:cmd.Class',
  },
  ['Instance'] = {
    kind = 'command',
    syntax = 'Instance ident binders : Class args := term.\nInstance ident binders : Class args := { field := term ; ... }.\nInstance ident binders : Class args.',
    summary = 'Declares an instance of a type class and registers it for resolution.',
    details = 'With no body it opens proof mode. Instances are global by default; use `#[local]` to keep them inside a section or module. Priority can be set with `| n`.',
    example = [[
Class Default (A : Type) : Type := {
  default : A;
}.

Instance default_nat : Default nat := { default := 0 }.

Compute (default : nat).]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/type-classes.html#coq:cmd.Instance',
  },
  ['Existing Instance'] = {
    kind = 'command',
    syntax = 'Existing Instance ident ... | priority.',
    summary = 'Registers an already defined constant as a type class instance.',
    details = '`Existing Instances` is the same command with several names. Useful for hypotheses in a section, or definitions built by hand.',
    example = [[
Class Default (A : Type) : Type := {
  default : A;
}.

Definition default_bool : Default bool := {| default := true |}.
Existing Instance default_bool.

Compute (default : bool).]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/type-classes.html#coq:cmd.Existing-Instance',
  },
  ['Theorem'] = {
    kind = 'command',
    syntax = 'Theorem ident binders : type.\nTheorem ident binders : type := term.',
    summary = 'States a theorem and starts proof mode.',
    details = 'The proof is opaque once closed with `Qed`. `Lemma`, `Fact`, `Remark`, `Corollary`, `Proposition` and `Property` do the same thing and differ only by name. Theorems cannot be unfolded.',
    example = [[
Theorem plus_zero_r : forall n : nat, n + 0 = n.
Proof.
  induction n as [| k IH].
  - reflexivity.
  - simpl. rewrite IH. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/definitions.html#coq:cmd.Theorem',
  },
  ['Lemma'] = {
    kind = 'command',
    syntax = 'Lemma ident binders : type.',
    summary = 'Same as `Theorem`.',
    details = 'Conventionally used for smaller results.',
    example = [[
Lemma and_swap : forall P Q : Prop, P /\ Q -> Q /\ P.
Proof.
  intros P Q [hp hq].
  split; assumption.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/definitions.html#coq:cmd.Lemma',
  },
  ['Fact'] = {
    kind = 'command',
    syntax = 'Fact ident binders : type.',
    summary = 'Same as `Theorem`.',
    details = 'Often used for a small local observation.',
    example = [[
Fact one_plus_one : 1 + 1 = 2.
Proof. reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/definitions.html#coq:cmd.Fact',
  },
  ['Remark'] = {
    kind = 'command',
    syntax = 'Remark ident binders : type.',
    summary = 'Same as `Theorem`.',
    details = 'Often used for a side note in a development.',
    example = [[
Remark zero_le_all : forall n : nat, 0 <= n.
Proof. intros n. apply le_0_n. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/definitions.html#coq:cmd.Remark',
  },
  ['Corollary'] = {
    kind = 'command',
    syntax = 'Corollary ident binders : type.',
    summary = 'Same as `Theorem`.',
    details = 'Used for results that follow quickly from an earlier one.',
    example = [[
From Stdlib Require Import Arith.

Lemma succ_pos : forall n : nat, 0 < S n.
Proof. intros n. apply Nat.lt_0_succ. Qed.

Corollary two_pos : 0 < 2.
Proof. apply succ_pos. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/definitions.html#coq:cmd.Corollary',
  },
  ['Proposition'] = {
    kind = 'command',
    syntax = 'Proposition ident binders : type.',
    summary = 'Same as `Theorem`.',
    example = [[
Proposition imp_refl : forall P : Prop, P -> P.
Proof. intros P hp. exact hp. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/definitions.html#coq:cmd.Proposition',
  },
  ['Goal'] = {
    kind = 'command',
    syntax = 'Goal type.',
    summary = 'Starts a proof of an anonymous statement.',
    details = 'Good for experiments, since it cannot be named or reused. Closing it with `Qed` or `Defined` throws the result away. Use `Admitted` or `Abort` to leave without a name.',
    example = [[
From Stdlib Require Import Arith.

Goal forall a b : nat, a + b = b + a.
Proof.
  intros a b. apply Nat.add_comm.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:cmd.Goal',
  },
  ['Proof'] = {
    kind = 'command',
    syntax = 'Proof.\nProof using ident ... .\nProof with tactic.\nProof term.',
    summary = 'Marks the start of the proof script.',
    details = 'It is optional and only changes behaviour with `using`, `with` or a term. `Proof with t` lets you write `tac...` to mean `tac; t`. `Proof using` declares which section variables the proof depends on.',
    example = [[
Lemma plus_zero_l : forall n : nat, 0 + n = n.
Proof.
  intros n. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:cmd.Proof',
  },
  ['Qed'] = {
    kind = 'command',
    syntax = 'Qed.',
    summary = 'Ends a proof and saves it as an opaque constant after the kernel checks it.',
    details = 'Opaque means the body cannot be unfolded by `simpl` or `compute`. Use `Defined` when the proof must compute.',
    example = [[
Lemma id_nat : forall n : nat, n = n.
Proof. intros n. reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:cmd.Qed',
  },
  ['Defined'] = {
    kind = 'command',
    syntax = 'Defined.',
    summary = 'Ends a proof and saves it as a transparent constant, so its body can be unfolded and computed.',
    details = 'Use it for proofs that produce data, or when later reduction goes through the proof, as with well-founded recursion.',
    example = [[
Definition pred_or_zero : forall n : nat, { m : nat | m = Nat.pred n }.
Proof.
  intros n. exists (Nat.pred n). reflexivity.
Defined.

Compute proj1_sig (pred_or_zero 5).]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:cmd.Defined',
  },
  ['Admitted'] = {
    kind = 'command',
    syntax = 'Admitted.',
    summary = 'Ends a proof without finishing it.',
    details = 'The statement is added as an axiom. Gives a warning on compile. It shows up in `Print Assumptions` as an axiom.',
    example = [[
Lemma todo : forall n : nat, n * 0 = 0.
Proof.
Admitted.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:cmd.Admitted',
  },
  ['Abort'] = {
    kind = 'command',
    syntax = 'Abort.\nAbort All.\nAbort ident.',
    summary = 'Throws away the current proof and defines nothing.',
    example = [[
Lemma maybe : forall n : nat, n + 1 = S n.
Proof.
  intros n.
Abort.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:cmd.Abort',
  },
  ['Axiom'] = {
    kind = 'command',
    syntax = 'Axiom ident : type.',
    summary = 'Declares a global assumption with no proof.',
    details = '`Parameter`, `Conjecture` are synonyms. Everything that uses an axiom shows it under `Print Assumptions`. An inconsistent axiom makes the whole development meaningless.',
    example = [[
Axiom excluded_middle : forall P : Prop, P \/ ~ P.

Lemma not_not_elim : forall P : Prop, ~ ~ P -> P.
Proof.
  intros P hnn.
  destruct (excluded_middle P) as [hp | hnp].
  - exact hp.
  - exfalso. apply hnn. exact hnp.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/assumptions.html#coq:cmd.Axiom',
  },
  ['Parameter'] = {
    kind = 'command',
    syntax = 'Parameter ident : type.\nParameters ident ... : type.',
    summary = 'Same as `Axiom`.',
    details = 'Conventionally used to declare an abstract constant or type.',
    example = [[
Parameter Key : Type.
Parameter key_eqb : Key -> Key -> bool.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/assumptions.html#coq:cmd.Parameter',
  },
  ['Variable'] = {
    kind = 'command',
    syntax = 'Variable ident ... : type.',
    summary = 'Adds a variable to the current section.',
    details = 'It becomes an extra argument of the definitions that use it. Only variables a definition actually mentions are abstracted. In proofs, use `Proof using` to control this.',
    example = [[
Section Pairs.
  Variable A : Type.
  Definition swap_pair (p : A * A) : A * A := (snd p, fst p).
End Pairs.

Check swap_pair.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/assumptions.html#coq:cmd.Variable',
  },
  ['Variables'] = {
    kind = 'command',
    syntax = 'Variables (ident ... : type) ... .',
    summary = 'Same as `Variable`.',
    details = 'Reads better when declaring more than one.',
    example = [[
Section Compose.
  Variables A B C : Type.
  Definition compose (f : B -> C) (g : A -> B) (x : A) : C := f (g x).
End Compose.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/assumptions.html#coq:cmd.Variables',
  },
  ['Hypothesis'] = {
    kind = 'command',
    syntax = 'Hypothesis ident ... : type.\nHypotheses ident ... : type.',
    summary = 'Same as `Variable`.',
    details = 'Conventionally used when the assumption is a proposition.',
    example = [[
Section Order.
  Variable A : Type.
  Variable le : A -> A -> Prop.
  Hypothesis le_refl : forall x, le x x.

  Lemma le_self : forall x : A, le x x.
  Proof. exact le_refl. Qed.
End Order.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/assumptions.html#coq:cmd.Hypothesis',
  },
  ['Context'] = {
    kind = 'command',
    syntax = 'Context binders.',
    summary = 'Adds assumptions to the section using binder syntax.',
    details = 'Also lets you declare type class arguments with `{}`.',
    example = [[
From Stdlib Require Import List.
Import ListNotations.

Class Eq (A : Type) := { eqb : A -> A -> bool }.

Section Lookup.
  Context {A : Type} `{Eq A}.

  Fixpoint mem (x : A) (l : list A) : bool :=
    match l with
    | nil => false
    | y :: rest => eqb x y || mem x rest
    end.
End Lookup.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/sections.html#coq:cmd.Context',
  },
  ['Section'] = {
    kind = 'command',
    syntax = 'Section ident.\n  ...\nEnd ident.',
    summary = 'Opens a section.',
    details = 'Its variables and local definitions are discharged when the section closes.',
    example = [[
Section Twice.
  Variable A : Type.
  Definition twice (f : A -> A) (x : A) : A := f (f x).
End Twice.

Check twice.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/sections.html#coq:cmd.Section',
  },
  ['End'] = {
    kind = 'command',
    syntax = 'End ident.',
    summary = 'Closes the innermost open `Section` or `Module` with that name.',
    example = [[
Module Small.
  Definition n := 3.
End Small.

Compute Small.n.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/sections.html#coq:cmd.End',
  },
  ['Module'] = {
    kind = 'command',
    syntax = 'Module ident.\n  ...\nEnd ident.\nModule ident : Sig := body.\nModule ident <: Sig := body.',
    summary = 'Defines a module, a named group of definitions that can be checked against a module type.',
    details = '`:` makes the signature opaque, hiding fields not in it. `<:` checks the signature but keeps everything visible.',
    example = [[
Module Nat_utils.
  Definition double (n : nat) := n + n.
  Lemma double_add : forall n, double n = n + n.
  Proof. reflexivity. Qed.
End Nat_utils.

Check Nat_utils.double_add.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/modules.html#coq:cmd.Module',
  },
  ['Module Type'] = {
    kind = 'command',
    syntax = 'Module Type ident.\n  ...\nEnd ident.',
    summary = 'Defines a module signature: the names and types a module must provide.',
    example = [[
Module Type ORDERED.
  Parameter t : Type.
  Parameter leb : t -> t -> bool.
End ORDERED.

Module NatOrdered : ORDERED.
  Definition t := nat.
  Definition leb := Nat.leb.
End NatOrdered.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/modules.html#coq:cmd.Module-Type',
  },
  ['Require'] = {
    kind = 'command',
    syntax = 'Require qualid ... .\nFrom qualid Require qualid ... .',
    summary = 'Loads a compiled library so its content can be used with qualified names.',
    details = 'It does not bring names into scope unqualified. Use `Require Import` for that. The library must be on the load path.',
    example = [[
From Stdlib Require List.

Check List.length.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/vernacular-commands.html#coq:cmd.Require',
  },
  ['Require Import'] = {
    kind = 'command',
    syntax = 'Require Import qualid ... .\nFrom qualid Require Import qualid ... .',
    summary = 'Loads a library and then imports it, so its names and notations are available unqualified.',
    example = [[
From Stdlib Require Import List.
Import ListNotations.

Check [1; 2; 3].]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/vernacular-commands.html#coq:cmd.Require-Import',
  },
  ['Require Export'] = {
    kind = 'command',
    syntax = 'Require Export qualid ... .',
    summary = 'Loads a library and exports it, so modules that import yours also see it.',
    example = [[
Require Export Stdlib.Arith.Arith.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/vernacular-commands.html#coq:cmd.Require-Export',
  },
  ['Import'] = {
    kind = 'command',
    syntax = 'Import qualid ... .',
    summary = 'Brings the names, notations and hints of an already loaded module into scope.',
    details = 'Works on modules and libraries. Scopes, instances and hints declared in them become active.',
    example = [[
From Stdlib Require Import List.
Import ListNotations.

Definition xs := [1; 2; 3].]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/modules.html#coq:cmd.Import',
  },
  ['Export'] = {
    kind = 'command',
    syntax = 'Export qualid ... .',
    summary = 'Like `Import`, and also re-exports the module to whoever imports the current one.',
    example = [[
Module Inner.
  Definition secret := 42.
End Inner.

Module Outer.
  Export Inner.
End Outer.

Import Outer.
Compute secret.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/modules.html#coq:cmd.Export',
  },
  ['From'] = {
    kind = 'command',
    syntax = 'From qualid Require Import qualid ... .\nFrom qualid Require qualid ... .',
    summary = 'Prefix for `Require` that looks the library up under a given root namespace.',
    details = 'Prefer it over fully qualified names, since it keeps working when a library moves inside its package.',
    example = [[
From Stdlib Require Import Arith.

Check Nat.add_comm.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/vernacular-commands.html#coq:cmd.From-…-Require',
  },
  ['Open Scope'] = {
    kind = 'command',
    syntax = 'Open Scope scope_name.',
    summary = 'Activates a notation scope so its notations apply to the following terms.',
    details = 'Inside a section or module the scope closes at the end unless you write `Global Open Scope`. A type bound to the scope opens it automatically.',
    example = [[
From Stdlib Require Import ZArith.
Open Scope Z_scope.

Check 3 + 4.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/user-extensions/syntax-extensions.html#coq:cmd.Open-Scope',
  },
  ['Close Scope'] = {
    kind = 'command',
    syntax = 'Close Scope scope_name.',
    summary = 'Deactivates a notation scope.',
    example = [[
Open Scope nat_scope.
Close Scope nat_scope.

Check (3 + 4)%nat.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/user-extensions/syntax-extensions.html#coq:cmd.Close-Scope',
  },
  ['Declare Scope'] = {
    kind = 'command',
    syntax = 'Declare Scope scope_name.',
    summary = 'Creates a new notation scope.',
    details = 'Declare it before using it in `Notation` or `Bind Scope`.',
    example = [[
Declare Scope vec_scope.
Delimit Scope vec_scope with vec.

Notation "x <+> y" := (x + y) (at level 50, left associativity) : vec_scope.

Check (1 <+> 2)%vec.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/user-extensions/syntax-extensions.html#coq:cmd.Declare-Scope',
  },
  ['Delimit Scope'] = {
    kind = 'command',
    syntax = 'Delimit Scope scope_name with key.',
    summary = 'Gives a scope a delimiting key, so you can write `(term)%key` to use it locally.',
    example = [[
Declare Scope my_scope.
Delimit Scope my_scope with my.
Notation "# n" := (S n) (at level 10) : my_scope.

Check (# 3)%my.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/user-extensions/syntax-extensions.html#coq:cmd.Delimit-Scope',
  },
  ['Bind Scope'] = {
    kind = 'command',
    syntax = 'Bind Scope scope_name with type ... .',
    summary = 'Makes a scope the default for terms whose expected type is the given type.',
    example = [[
Inductive money : Type := Cents : nat -> money.

Declare Scope money_scope.
Bind Scope money_scope with money.
Notation "<$ n $>" := (Cents n) : money_scope.

Check fun m : money => m.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/user-extensions/syntax-extensions.html#coq:cmd.Bind-Scope',
  },
  ['Notation'] = {
    kind = 'command',
    syntax = 'Notation "string" := term (modifiers) : scope.\nNotation ident := term.',
    summary = 'Defines a notation for parsing and printing.',
    details = 'Without a quoted pattern it is an abbreviation. Modifiers set `at level n`, associativity, and `only parsing` or `only printing`. Notations in a scope only apply while the scope is open.',
    example = [[
Notation "x ++' y" := (x + y + 1) (at level 50, left associativity).

Check 1 ++' 2.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/user-extensions/syntax-extensions.html#coq:cmd.Notation',
  },
  ['Infix'] = {
    kind = 'command',
    syntax = 'Infix "op" := term (modifiers) : scope.',
    summary = 'Shortcut for `Notation` that defines an infix operator for a two-argument function.',
    example = [[
From Stdlib Require Import Bool.

Definition xor (a b : bool) : bool := negb (Bool.eqb a b).
Infix "(+)" := xor (at level 50).

Compute (true (+) false).]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/user-extensions/syntax-extensions.html#coq:cmd.Infix',
  },
  ['Reserved Notation'] = {
    kind = 'command',
    syntax = 'Reserved Notation "string" (modifiers).',
    summary = 'Declares a notation and its parsing level before its definition exists, so it can be used in the definition itself.',
    example = [[
Reserved Notation "n ~> m" (at level 70).

Inductive reach : nat -> nat -> Prop :=
  | reach_refl : forall n, n ~> n
  | reach_step : forall n m, n ~> m -> n ~> S m
where "n ~> m" := (reach n m).]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/user-extensions/syntax-extensions.html#coq:cmd.Reserved-Notation',
  },
  ['where'] = {
    kind = 'term',
    syntax = 'Inductive ... := ... where "string" := term : scope.\nFixpoint ... := ... where "string" := term.',
    summary = 'Attaches a notation to an `Inductive`, `Fixpoint` or similar command so it can be used inside the definition.',
    details = 'The notation must be declared first with `Reserved Notation` when the definition itself uses it.',
    example = [[
Reserved Notation "x <=' y" (at level 70).

Inductive le' : nat -> nat -> Prop :=
  | le'_n : forall n, n <=' n
  | le'_S : forall n m, n <=' m -> n <=' S m
where "x <=' y" := (le' x y).]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/user-extensions/syntax-extensions.html#coq:cmd.Notation',
  },
  ['Arguments'] = {
    kind = 'command',
    syntax = 'Arguments qualid args : modifiers.\nArguments qualid {implicit} (explicit) / ! .',
    summary = 'Sets implicit arguments, scopes, reduction behaviour and renamings for a constant after it is defined.',
    details = 'Braces make an argument implicit. `!` forces an argument to reduce to a constructor before `simpl` unfolds. `/` sets how many arguments `simpl` needs. `: clear implicits` resets them. `: simpl never` stops `simpl` from unfolding.',
    example = [[
Definition const_fn {A B : Type} (a : A) (b : B) : A := a.
Arguments const_fn {A B} a b.
Arguments const_fn : clear implicits.

Check const_fn nat nat 1 2.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/extensions/arguments-command.html#coq:cmd.Arguments',
  },
  ['Implicit Types'] = {
    kind = 'command',
    syntax = 'Implicit Types ident ... : type.',
    summary = 'Declares a default type for binders with the given names, so you can leave out the type annotation.',
    example = [[
Implicit Types n m : nat.

Definition max3 n m k := Nat.max n (Nat.max m k).

Check max3.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/extensions/implicit-arguments.html#coq:cmd.Implicit-Types',
  },
  ['Set'] = {
    kind = 'command',
    syntax = 'Set flag.\nSet option value.\nSet (the sort of small types, in terms)',
    summary = 'As a command, sets a flag or option; as a term, it is the sort of computational types like `nat`.',
    details = 'The command takes effect for the rest of the file unless wrapped in `Local`/`Global`. Use `Unset` to turn it off.',
    example = [[
Set Implicit Arguments.
Set Printing Width 60.

Definition first_of {A : Type} (p : A * A) := fst p.
Check nat : Set.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/basic.html#coq:cmd.Set',
  },
  ['Unset'] = {
    kind = 'command',
    syntax = 'Unset flag.\nUnset option.',
    summary = 'Turns a flag off or restores the default of an option.',
    example = [[
Unset Implicit Arguments.
Unset Strict Implicit.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/basic.html#coq:cmd.Unset',
  },
  ['Set Printing All'] = {
    kind = 'command',
    syntax = 'Set Printing All.\nUnset Printing All.',
    summary = 'Shows terms with no notations, implicit arguments or coercions hidden.',
    details = 'Handy when a rewrite fails to match or two terms look equal and are not. It is verbose, so turn it off after.',
    example = [[
Set Printing All.
Check fun n : nat => n + 1.
Unset Printing All.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/vernacular-commands.html#coq:flag.Printing-All',
  },
  ['Hint'] = {
    kind = 'command',
    syntax = 'Hint Resolve | Immediate | Constructors | Unfold | Rewrite | Extern ... : db.',
    summary = 'Adds facts to a hint database used by `auto`, `eauto` and `trivial`.',
    details = 'The `Hint` keyword is followed by a kind: `Resolve`, `Immediate`, `Constructors`, `Unfold`, `Rewrite`, `Extern`, `Transparent`, `Opaque`, `Cut` or `Mode`. Without `: db` the hint goes in the `core` database.',
    example = [[
From Stdlib Require Import Arith.

Lemma le_add : forall n m : nat, n <= n + m.
Proof. intros. apply Nat.le_add_r. Qed.

Create HintDb arith_extra.
Hint Resolve le_add : arith_extra.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/auto.html#coq:cmd.Hint-Resolve',
  },
  ['Hint Resolve'] = {
    kind = 'command',
    syntax = 'Hint Resolve term ... : db.\nHint Resolve -> term : db.\nHint Resolve <- term : db.',
    summary = 'Lets `auto` and `eauto` apply the given lemmas or constructors to the goal.',
    details = 'With `->` or `<-` an equivalence is used in one direction. Add `| n` after the term to set its priority. Hints for `auto` must resolve without leftover existentials; use `eauto` otherwise.',
    example = [[
Lemma even_zero : exists k, 0 = 2 * k.
Proof. exists 0. reflexivity. Qed.

Hint Resolve even_zero : core.

Goal exists k, 0 = 2 * k.
Proof. auto. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/auto.html#coq:cmd.Hint-Resolve',
  },
  ['Hint Constructors'] = {
    kind = 'command',
    syntax = 'Hint Constructors ind ... : db.',
    summary = 'Adds every constructor of an inductive type as a `Hint Resolve`.',
    example = [[
Inductive even : nat -> Prop :=
  | even_O : even 0
  | even_SS : forall n, even n -> even (S (S n)).

Hint Constructors even : core.

Goal even 4.
Proof. auto. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/auto.html#coq:cmd.Hint-Constructors',
  },
  ['Hint Unfold'] = {
    kind = 'command',
    syntax = 'Hint Unfold qualid ... : db.',
    summary = 'Lets `auto` unfold the given definitions while searching.',
    example = [[
Definition same (n : nat) := n = n.
Hint Unfold same : core.

Goal same 3.
Proof. auto. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/auto.html#coq:cmd.Hint-Unfold',
  },
  ['Hint Rewrite'] = {
    kind = 'command',
    syntax = 'Hint Rewrite -> | <- term ... : db.\nHint Rewrite term ... using tactic : db.',
    summary = 'Adds equations to a rewriting database used by `autorewrite`.',
    details = 'The database must be created first with `Create Rewrite HintDb`. Rewrites are applied left to right unless `<-` is given. Equations must not loop.',
    example = [[
From Stdlib Require Import Arith.

Create Rewrite HintDb arith_simp.
Hint Rewrite Nat.add_0_r Nat.mul_1_r : arith_simp.

Goal forall n : nat, n + 0 + n * 1 = n + n.
Proof. intros n. autorewrite with arith_simp. reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/auto.html#coq:cmd.Hint-Rewrite',
  },
  ['Hint Extern'] = {
    kind = 'command',
    syntax = 'Hint Extern cost pattern => tactic : db.',
    summary = 'Adds a hint that runs an arbitrary tactic when the goal matches a pattern.',
    details = 'Lower cost is tried first. The pattern restricts when the hint is considered. It is the way to teach `auto` about things that are not plain applications.',
    example = [[
From Stdlib Require Import Lia.

Hint Extern 5 (_ <= _) => lia : core.

Goal forall n m : nat, n <= n + m.
Proof. auto. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/auto.html#coq:cmd.Hint-Extern',
  },
  ['Create HintDb'] = {
    kind = 'command',
    syntax = 'Create HintDb ident discriminated.',
    summary = 'Creates a new empty hint database.',
    details = 'Use it with `auto with ident`. Add `discriminated` to index hints by transparent-free keys, which is faster but stricter in matching.',
    example = [[
From Stdlib Require Import Arith.

Create HintDb mylist.
Hint Resolve Nat.le_refl : mylist.

Goal 3 <= 3.
Proof. auto with mylist. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/auto.html#coq:cmd.Create-HintDb',
  },
  ['Search'] = {
    kind = 'command',
    syntax = 'Search search_item ... .\nSearch search_item ... inside qualid.\nSearch ... outside qualid.',
    summary = 'Lists constants whose statement matches every search item.',
    details = 'Items can be a name in quotes (substring), a pattern with `_`, or `-` in front to exclude. Use `inside` and `outside` to restrict by module. Ordered by relevance.',
    example = [[
Search (_ + 0 = _).
Search "comm" nat.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/vernacular-commands.html#coq:cmd.Search',
  },
  ['SearchPattern'] = {
    kind = 'command',
    syntax = 'SearchPattern pattern.',
    summary = 'Lists lemmas whose conclusion matches the pattern.',
    details = 'Older; `Search` does the same with more options.',
    example = [[
SearchPattern (_ + _ = _ + _).]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/vernacular-commands.html#coq:cmd.SearchPattern',
  },
  ['SearchRewrite'] = {
    kind = 'command',
    syntax = 'SearchRewrite pattern.',
    summary = 'Lists equations whose one side matches the pattern, useful for finding what to `rewrite` with.',
    example = [[
SearchRewrite (_ * 1).]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/vernacular-commands.html#coq:cmd.SearchRewrite',
  },
  ['Check'] = {
    kind = 'command',
    syntax = 'Check term.\nCheck term : type.',
    summary = 'Prints the type of a term, and fails if the term does not typecheck.',
    details = 'With `: type` it checks the term against that type, and still prints the type of the term. Not needed inside a proof, where `Check` also sees the goal context.',
    example = [[
From Stdlib Require Import Arith.

Check Nat.add_comm.
Check (fun n : nat => n + 1).]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/vernacular-commands.html#coq:cmd.Check',
  },
  ['Print'] = {
    kind = 'command',
    syntax = 'Print qualid.\nPrint Print_item.',
    summary = 'Shows the definition of a constant, inductive, module or section, with its type.',
    details = 'Many variants exist: `Print Assumptions`, `Print Hint`, `Print HintDb`, `Print Instances`, `Print Scope`, `Print Libraries`, `Print Universes`, `Print Coercions`.',
    example = [[
Print nat.
Print Nat.add.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/vernacular-commands.html#coq:cmd.Print',
  },
  ['Print Assumptions'] = {
    kind = 'command',
    syntax = 'Print Assumptions qualid.',
    summary = 'Lists the axioms and admitted lemmas a theorem depends on.',
    details = 'Prints `Closed under the global context` when there are none. Run it on your main results to make sure no `Admitted` slipped in.',
    example = [[
Lemma uses_nothing : 1 + 1 = 2.
Proof. reflexivity. Qed.

Print Assumptions uses_nothing.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/vernacular-commands.html#coq:cmd.Print-Assumptions',
  },
  ['Print Hint'] = {
    kind = 'command',
    syntax = 'Print Hint.\nPrint Hint qualid.\nPrint HintDb ident.',
    summary = 'Shows the hints registered for the current goal, a constant, or a whole database.',
    example = [[
Print HintDb core.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/auto.html#coq:cmd.Print-Hint',
  },
  ['Print Instances'] = {
    kind = 'command',
    syntax = 'Print Instances qualid.',
    summary = 'Lists the instances declared for a type class.',
    example = [[
Class Inhab (A : Type) := inhab : A.
Instance inhab_nat : Inhab nat := 0.
Instance inhab_bool : Inhab bool := true.

Print Instances Inhab.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/type-classes.html#coq:cmd.Print-Instances',
  },
  ['Print Scope'] = {
    kind = 'command',
    syntax = 'Print Scope scope_name.\nPrint Scopes.',
    summary = 'Lists the notations of a scope.',
    details = '`Print Scopes` shows all scopes and their bindings.',
    example = [[
Print Scope nat_scope.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/user-extensions/syntax-extensions.html#coq:cmd.Print-Scope',
  },
  ['About'] = {
    kind = 'command',
    syntax = 'About qualid.',
    summary = "Shows a name's type, its implicit arguments, scopes, and where it is defined.",
    details = 'Unlike `Check`, it works on notations and gives the kind (constant, constructor, inductive). Good first stop when a name behaves oddly.',
    example = [[
About Nat.add.
About list.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/vernacular-commands.html#coq:cmd.About',
  },
  ['Locate'] = {
    kind = 'command',
    syntax = 'Locate qualid.\nLocate "notation".',
    summary = 'Tells you which definition a name or notation refers to, with its full path.',
    details = 'Use it to find what a symbol like `"_ <= _"` means, or which `add` you are getting.',
    example = [[
Locate "+".
Locate nat.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/vernacular-commands.html#coq:cmd.Locate',
  },
  ['Compute'] = {
    kind = 'command',
    syntax = 'Compute term.',
    summary = 'Evaluates a term fully with `cbv` and prints the result.',
    example = [[
Fixpoint fact (n : nat) : nat :=
  match n with
  | 0 => 1
  | S k => n * fact k
  end.

Compute fact 5.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:cmd.Compute',
  },
  ['Eval'] = {
    kind = 'command',
    syntax = 'Eval strategy in term.',
    summary = 'Reduces a term with a chosen strategy such as `simpl`, `cbv` or `lazy`, and prints it.',
    details = 'The strategy can take `[ids]` or `-[ids]` to unfold only or all but those constants. Without a strategy, use `Compute`.',
    example = [[
Eval simpl in (fun n : nat => n + 0) 3.
Eval cbv in 2 + 3.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:cmd.Eval',
  },
  ['Show'] = {
    kind = 'command',
    syntax = 'Show.\nShow n.\nShow Proof.\nShow Existentials.\nShow Intros.',
    summary = 'Prints the current goals.',
    details = '`Show n` prints the n-th, `Show Proof` the partial proof term.',
    example = [[
Lemma and_comm_ex : forall P Q : Prop, P /\ Q -> Q /\ P.
Proof.
  intros P Q h.
  Show.
  Show Proof.
  tauto.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:cmd.Show',
  },
  ['Opaque'] = {
    kind = 'command',
    syntax = 'Opaque qualid ... .',
    summary = 'Stops conversion tactics from unfolding the given constants.',
    details = 'Reverse it with `Transparent`. Handy to keep `simpl` or `cbn` from expanding a function into something unreadable.',
    example = [[
Definition big (n : nat) : nat := n * n * n.
Opaque big.

Goal big 2 = big 2.
Proof. reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:cmd.Opaque',
  },
  ['Transparent'] = {
    kind = 'command',
    syntax = 'Transparent qualid ... .',
    summary = 'Makes opaque constants unfoldable again.',
    example = [[
Definition sq (n : nat) : nat := n * n.
Opaque sq.
Transparent sq.

Goal sq 3 = 9.
Proof. reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:cmd.Transparent',
  },
  ['Program'] = {
    kind = 'command',
    syntax = 'Program Definition ident binders : type := term.\nProgram Fixpoint ident binders {measure f} : type := term.',
    summary = 'Writes definitions with side conditions left as obligations to be proved after.',
    details = 'Works on `Definition`, `Fixpoint`, `Instance` and `Lemma`. Proof obligations become goals you solve with `Next Obligation` or `Obligation n`. `{measure f}` and `{wf R x}` enable well-founded recursion.',
    example = [[
From Stdlib Require Import Program Arith.

#[local] Obligation Tactic := idtac.

Program Definition succ_pos (n : nat) : { m : nat | 0 < m } := S n.
Next Obligation.
  intros n. apply Nat.lt_0_succ.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/program.html#coq:attr.Program',
  },
  ['Obligation'] = {
    kind = 'command',
    syntax = 'Obligation n.\nObligation n of ident.\nObligation Tactic := tactic.',
    summary = 'Starts the proof of the n-th obligation left by a `Program` definition.',
    example = [[
From Stdlib Require Import Arith.
From Stdlib Require Import Program.

#[local] Obligation Tactic := idtac.

Program Definition succ_nat (n : nat) : { m : nat | m > n } := exist _ (S n) _.
Obligation 1.
  intros n. apply Nat.lt_succ_diag_r.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/program.html#coq:cmd.Obligation',
  },
  ['Obligations'] = {
    kind = 'command',
    syntax = 'Obligations.\nObligations of ident.',
    summary = 'Lists the obligations still left to prove for the current `Program` definition.',
    example = [[
From Stdlib Require Import Program Lia.

#[local] Obligation Tactic := idtac.

Program Definition ge_zero (n : nat) : { m : nat | m >= 0 } := exist _ n _.
Obligations.
Next Obligation. intros n. simpl. lia. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/program.html#coq:cmd.Obligations',
  },
  ['Next Obligation'] = {
    kind = 'command',
    syntax = 'Next Obligation.\nNext Obligation of ident.',
    summary = 'Starts the proof of the first unsolved obligation of the last `Program` definition.',
    example = [[
From Stdlib Require Import Program.

#[local] Obligation Tactic := idtac.

Program Definition plus_one (n : nat) : { m : nat | m = n + 1 } := exist _ (n + 1) _.
Next Obligation.
  intros n. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/program.html#coq:cmd.Next-Obligation',
  },
  ['Functional Scheme'] = {
    kind = 'command',
    syntax = 'Functional Scheme ident := Induction for ident Sort sort.',
    summary = 'Generates an induction principle that follows the recursive calls of a function.',
    details = 'The result is what `functional induction` uses. `Function` produces these automatically.',
    example = [[
From Stdlib Require Import FunInd.

Fixpoint evenb (n : nat) : bool :=
  match n with
  | 0 => true
  | 1 => false
  | S (S k) => evenb k
  end.

Functional Scheme evenb_ind' := Induction for evenb Sort Prop.
Check evenb_ind'.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/using/libraries/funind.html#coq:cmd.Functional-Scheme',
  },
  ['Scheme'] = {
    kind = 'command',
    syntax = 'Scheme ident := Induction for ind Sort sort.\nScheme Equality for ind.',
    summary = 'Generates an induction or case principle for an inductive type, or decidable equality with `Scheme Equality`.',
    details = 'Useful for mutual inductives, where you can combine schemes, and for sorts like `Set` or `Type` that Rocq does not generate by default.',
    example = [[
Inductive color := Red | Green | Blue.

Scheme Equality for color.
Check color_beq.
Check color_eq_dec.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:cmd.Scheme',
  },
  ['Ltac'] = {
    kind = 'command',
    syntax = 'Ltac ident ident ... := tactic\n  with ident ident ... := tactic.',
    summary = 'Defines a named tactic, optionally with arguments and recursion.',
    details = 'Arguments are bound by name. Use `Ltac name := ...` again to redefine it, with `::=`. Ltac2 is the newer language.',
    example = [[
Ltac split_all := repeat split.

Goal True /\ True /\ True.
Proof. split_all; exact I. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:cmd.Ltac',
  },
  ['Ltac2'] = {
    kind = 'command',
    syntax = 'Ltac2 ident := fun args => expr.\nLtac2 Type ...\nLtac2 Notation ...',
    summary = 'Defines a function or value in Ltac2, the typed tactic language shipped with Rocq.',
    details = 'Needs `From Ltac2 Require Import Ltac2.`. Ltac2 code is ML-like, with types and `Control.zero`/`plus` for failure. Use `Set Default Proof Mode "Ltac2"` to write Ltac2 in proofs, or `ltac2:(...)` inside a term.',
    example = [[
From Ltac2 Require Import Ltac2.
Set Default Proof Mode "Ltac2".

Ltac2 prove_refl () := reflexivity.

Goal 2 + 2 = 4.
Proof. prove_refl (). Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac2.html#coq:cmd.Ltac2',
  },
  ['Tactic Notation'] = {
    kind = 'command',
    syntax = 'Tactic Notation "name" ident ... := tactic.',
    summary = 'Defines a new tactic syntax with typed arguments, outside of Ltac proper.',
    details = 'Arguments are written like `ident(x)`, `constr(t)`, `tactic(tac)`. Use it when you want a keyword-style tactic such as `my_rewrite t in h`.',
    example = [[
From Stdlib Require Import Arith.

Tactic Notation "rewrite_both" constr(a) constr(b) :=
  rewrite a; rewrite b.

Goal forall n : nat, 0 + n + 0 = n.
Proof.
  intros n.
  rewrite_both Nat.add_0_r Nat.add_0_l.
  reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/user-extensions/syntax-extensions.html#coq:cmd.Tactic-Notation',
  },
  ['Coercion'] = {
    kind = 'command',
    syntax = 'Coercion qualid : class >-> class.\nCoercion ident binders := term.',
    summary = 'Registers a function that Rocq inserts automatically when a term has the wrong type.',
    details = 'Declared with the `:>` shorthand in records, or `Coercion f : A >-> B.` for existing functions. Use `Set Printing Coercions` to see them.',
    example = [[
Definition bool_to_nat (b : bool) : nat := if b then 1 else 0.
Coercion bool_to_nat : bool >-> nat.

Check 2 + true.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/implicit-coercions.html#coq:cmd.Coercion',
  },
  ['Canonical'] = {
    kind = 'command',
    syntax = 'Canonical Structure qualid.\n#[canonical] Definition ...',
    summary = 'Declares a record instance as the default for unification to use when it needs a structure for a given value.',
    details = 'Used in the hierarchy-builder style of libraries. The newer `#[canonical]` attribute works on `Definition` and record fields.',
    example = [[
Structure type_with_default := {
  carrier : Type;
  dflt : carrier;
}.

Canonical Structure nat_default := {| carrier := nat; dflt := 0 |}.
Check (dflt _ : nat).]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/extensions/canonical.html#coq:cmd.Canonical-Structure',
  },
  ['Typeclasses eauto'] = {
    kind = 'command',
    syntax = 'Typeclasses eauto := depth.\nTypeclasses eauto := debug.',
    summary = 'Sets the search depth or enables debug output for type class resolution.',
    details = 'Also a tactic, `typeclasses eauto`, which runs the resolution engine on the current goal.',
    example = [[
Typeclasses eauto := 20.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/type-classes.html#coq:cmd.Typeclasses-eauto',
  },
  ['Fail'] = {
    kind = 'command',
    syntax = 'Fail command.',
    summary = 'Runs a command and succeeds only if it fails.',
    details = 'The error message is shown as info. Good for documenting that something is rejected. It does not change any state. Also usable before a tactic as `Fail tac` inside a proof.',
    example = [[
Fail Check (1 + true).
Fail Definition bad : nat := true.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/vernacular-commands.html#coq:cmd.Fail',
  },
  ['Time'] = {
    kind = 'command',
    syntax = 'Time command.',
    summary = 'Runs a command and prints how long it took.',
    example = [[
Time Compute 100 * 100.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/vernacular-commands.html#coq:cmd.Time',
  },
  ['Timeout'] = {
    kind = 'command',
    syntax = 'Timeout seconds command.',
    summary = 'Runs a command and aborts it with an error if it takes longer than the limit.',
    example = [[
Timeout 5 Compute 10 + 10.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/vernacular-commands.html#coq:cmd.Timeout',
  },
  ['Redirect'] = {
    kind = 'command',
    syntax = 'Redirect "file" command.',
    summary = 'Sends the output of a command to a file, appending the `.out` extension.',
    example = [[
Redirect "nat_info" Print nat.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/vernacular-commands.html#coq:cmd.Redirect',
  },
  ['Succeed'] = {
    kind = 'command',
    syntax = 'Succeed command.',
    summary = 'Runs a command, shows its output, and discards its effect on the state.',
    example = [[
Succeed Definition scratch := 42.
Fail Check scratch.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/vernacular-commands.html#coq:cmd.Succeed',
  },
  ['intro'] = {
    kind = 'tactic',
    syntax = 'intro ident\nintro\nintro ident after ident\nintro ident at top',
    summary = 'Moves one hypothesis or bound variable from the goal into the context.',
    details = '`intros` does several at once. With no name, Rocq picks one. Unfolds definitions if needed to expose a `forall` or `->`.',
    example = [[
Lemma const_fn : forall A B : Type, A -> B -> A.
Proof.
  intro A. intro B. intro a. intro b.
  exact a.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.intro',
  },
  ['intros'] = {
    kind = 'tactic',
    syntax = 'intros intro_pattern ...\nintros\nintros until ident|natural',
    summary = 'Introduces several hypotheses or variables at once.',
    details = 'Like `intro`, but takes patterns and repeats. Plain `intros` introduces everything it can, naming things automatically. Patterns: `?` fresh name, `_` clear, `[a b]` destruct, `(a & b)` conjunction, `->` and `<-` rewrite and clear, `%` apply a lemma.',
    example = [[
Lemma and_to_or : forall P Q : Prop, P /\ Q -> P \/ Q.
Proof.
  intros P Q [hp hq].
  left. exact hp.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.intros',
  },
  ['eintros'] = {
    kind = 'tactic',
    syntax = 'eintros intro_pattern ...',
    summary = 'Like `intros`, but allows patterns that leave existential variables, like `->` with unresolved terms.',
    example = [[
Lemma use_eq : forall (f : nat -> nat) (a b : nat), (exists k, f k = a) -> a = b -> exists k, f k = b.
Proof.
  eintros f a b [k hk] ->.
  exists k. exact hk.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.eintros',
  },
  ['intros until'] = {
    kind = 'tactic',
    syntax = 'intros until ident\nintros until natural',
    summary = 'Introduces hypotheses up to and including the named one, or the n-th product.',
    example = [[
Lemma pick_second : forall a b c : nat, a = b -> b = c -> a = c.
Proof.
  intros until 2.
  rewrite H. exact H0.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.intros-until',
  },
  ['apply'] = {
    kind = 'tactic',
    syntax = 'apply term, ...\napply term with bindings\napply term in ident\napply term as intro_pattern',
    summary = 'Unifies the goal with the conclusion of a term and leaves its premises as new goals.',
    details = 'Unlike `exact` it can leave subgoals. Arguments that cannot be found by unification must be given with `with (x := ...)`. `apply ... in h` works forward on a hypothesis.',
    example = [[
From Stdlib Require Import Arith.

Lemma le_trans_ex : forall a b c : nat, a <= b -> b <= c -> a <= c.
Proof.
  intros a b c hab hbc.
  apply Nat.le_trans with b.
  - exact hab.
  - exact hbc.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.apply',
  },
  ['eapply'] = {
    kind = 'tactic',
    syntax = 'eapply term, ...\neapply term with bindings',
    summary = 'Like `apply`, but arguments it cannot infer become existential variables instead of an error.',
    details = 'The new evars must be solved by later goals or unification. Needed when the middle term of `le_trans` is not yet known.',
    example = [[
From Stdlib Require Import Arith.

Lemma le_trans_ex : forall a b c : nat, a <= b -> b <= c -> a <= c.
Proof.
  intros a b c hab hbc.
  eapply Nat.le_trans.
  - exact hab.
  - exact hbc.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.eapply',
  },
  ['simple apply'] = {
    kind = 'tactic',
    syntax = 'simple apply term, ...',
    summary = 'A weaker `apply` that does not unfold the goal or use conversion beyond syntactic matching.',
    example = [[
From Stdlib Require Import Arith.

Lemma ex_simple : forall n : nat, n <= n.
Proof.
  intros n. simple apply Nat.le_refl.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.simple-apply',
  },
  ['rapply'] = {
    kind = 'tactic',
    syntax = 'rapply term',
    summary = 'Like `eapply`, but also works when the term needs more arguments than the goal shows, for recursive types.',
    example = [[
From Stdlib Require Import Setoid.
Lemma rapply_ex : forall P Q : Prop, (P -> Q) -> P -> Q.
Proof.
  intros P Q f p.
  rapply f. exact p.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.rapply',
  },
  ['lapply'] = {
    kind = 'tactic',
    syntax = 'lapply term',
    summary = 'Applies `f : A -> B` to goal `B`, leaving `A` as the new goal.',
    example = [[
Lemma lapply_ex : forall P Q : Prop, (P -> Q) -> P -> Q.
Proof.
  intros P Q f p.
  lapply f. exact (fun x => x). exact p.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.lapply',
  },
  ['exact'] = {
    kind = 'tactic',
    syntax = 'exact term',
    summary = "Closes the goal with the given term, which must have exactly the goal's type.",
    example = [[
Lemma pair_ex : 1 = 1 /\ 2 = 2.
Proof.
  exact (conj eq_refl eq_refl).
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.exact',
  },
  ['eexact'] = {
    kind = 'tactic',
    syntax = 'eexact term',
    summary = 'Like `exact`, but missing arguments become existential variables.',
    example = [[
Lemma eexact_ex : forall P : nat -> Prop, P 1 -> exists n, P n.
Proof.
  intros P h. eexists. eexact h.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.eexact',
  },
  ['exact_no_check'] = {
    kind = 'tactic',
    syntax = 'exact_no_check term',
    summary = 'Closes the goal with a term without type checking it.',
    details = 'The kernel still checks at `Qed`. Used by tactic authors and reflective tactics to avoid checking twice. If the term is wrong, the failure comes at `Qed`.',
    example = [[
Lemma no_check_ex : 2 + 2 = 4.
Proof.
  exact_no_check (eq_refl 4).
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.exact_no_check',
  },
  ['assumption'] = {
    kind = 'tactic',
    syntax = 'assumption',
    summary = 'Closes the goal if a hypothesis has exactly its type.',
    example = [[
Lemma assm_ex : forall P Q : Prop, P -> Q -> P.
Proof.
  intros P Q hp hq. assumption.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.assumption',
  },
  ['eassumption'] = {
    kind = 'tactic',
    syntax = 'eassumption',
    summary = 'Like `assumption`, but may instantiate existential variables to match a hypothesis.',
    example = [[
Lemma eassm_ex : forall (P : nat -> Prop), P 3 -> exists n, P n.
Proof.
  intros P h. eexists. eassumption.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.eassumption',
  },
  ['reflexivity'] = {
    kind = 'tactic',
    syntax = 'reflexivity',
    summary = 'Closes goals of the form `x = x`, or any registered reflexive relation, up to conversion.',
    details = 'Reduction can be needed to see both sides are equal. If the sides only match after rewriting, it fails.',
    example = [[
Lemma refl_ex : 2 * 3 = 6.
Proof. reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.reflexivity',
  },
  ['symmetry'] = {
    kind = 'tactic',
    syntax = 'symmetry\nsymmetry in ident',
    summary = 'Swaps the two sides of an equation or any symmetric relation in the goal or a hypothesis.',
    example = [[
Lemma sym_ex : forall a b : nat, a = b -> b = a.
Proof.
  intros a b h. symmetry. exact h.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.symmetry',
  },
  ['transitivity'] = {
    kind = 'tactic',
    syntax = 'transitivity term\netransitivity',
    summary = 'Splits `a = c` into `a = term` and `term = c`.',
    details = '`etransitivity` leaves the middle term as an evar.',
    example = [[
Lemma trans_ex : forall a b c : nat, a = b -> b = c -> a = c.
Proof.
  intros a b c h1 h2.
  transitivity b.
  - exact h1.
  - exact h2.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.transitivity',
  },
  ['etransitivity'] = {
    kind = 'tactic',
    syntax = 'etransitivity',
    summary = 'Like `transitivity`, but the middle term is an existential variable to be filled in later.',
    example = [[
Lemma etrans_ex : forall a b c : nat, a = b -> b = c -> a = c.
Proof.
  intros a b c h1 h2.
  etransitivity.
  - exact h1.
  - exact h2.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.etransitivity',
  },
  ['rewrite'] = {
    kind = 'tactic',
    syntax = 'rewrite term\nrewrite -> term\nrewrite <- term\nrewrite term in ident\nrewrite term at occurrences\nrewrite !term\nrewrite ?term\nrewrite term, term ...',
    summary = 'Replaces occurrences of the left side of an equation with its right side in the goal or a hypothesis.',
    details = '`<-` goes right to left. `at 1 2` limits to given occurrences. `!` rewrites at least once and repeats, `?` repeats zero or more times. Multiple lemmas can be given, separated by commas. It creates a side goal for each premise of the lemma.',
    example = [[
From Stdlib Require Import Arith.

Lemma rewrite_ex : forall a b : nat, a = b -> a + 0 = b.
Proof.
  intros a b h.
  rewrite Nat.add_0_r.
  rewrite h. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.rewrite',
  },
  ['erewrite'] = {
    kind = 'tactic',
    syntax = 'erewrite term\nerewrite term in ident',
    summary = 'Like `rewrite`, but premises it cannot determine become existential variables instead of an error.',
    example = [[
Lemma erewrite_ex : forall (f : nat -> nat), (forall x, f x = x) -> f (f 2) = 2.
Proof.
  intros f h.
  erewrite h. erewrite h. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.erewrite',
  },
  ['setoid_rewrite'] = {
    kind = 'tactic',
    syntax = 'setoid_rewrite term\nsetoid_rewrite -> term at occurrences\nsetoid_rewrite term in ident',
    summary = 'Rewrites with an equivalence relation and works under binders, as long as the context has `Proper` instances.',
    details = 'Use it where plain `rewrite` fails because of a lambda or a quantifier. Needs `Setoid` loaded.',
    example = [[
From Stdlib Require Import Setoid.

Lemma sr_ex : forall P Q : nat -> Prop, (forall n, P n <-> Q n) -> (forall n, P n) <-> (forall n, Q n).
Proof.
  intros P Q h.
  setoid_rewrite h. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/generalized-rewriting.html#coq:tacn.setoid_rewrite',
  },
  ['rewrite_strat'] = {
    kind = 'tactic',
    syntax = 'rewrite_strat strategy\nrewrite_strat strategy in ident',
    summary = 'Rewrites with a user-written strategy that combines rewrite rules, such as `bottomup` or `repeat`.',
    details = 'Strategies include `term`, `<- term`, `topdown s`, `bottomup s`, `repeat s`, `s ; s`, `choice s s`, `try s`, `fold`, `eval`. Use it when `setoid_rewrite` rewrites in the wrong order.',
    example = [[
From Stdlib Require Import Arith.

Lemma rs_ex : forall n : nat, (n + 0) + 0 = n.
Proof.
  intros n.
  rewrite_strat bottomup Nat.add_0_r.
  reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/generalized-rewriting.html#coq:tacn.rewrite_strat',
  },
  ['replace'] = {
    kind = 'tactic',
    syntax = 'replace term with term\nreplace term with term in ident\nreplace term with term by tactic',
    summary = 'Replaces one term by another and adds a goal that they are equal.',
    details = 'The new equality goal comes last, or is solved by the `by` tactic. `replace term by ...` is not valid; always use `with`.',
    example = [[
From Stdlib Require Import Arith.

Lemma replace_ex : forall a b : nat, a + b = b + a.
Proof.
  intros a b.
  replace (a + b) with (b + a) by apply Nat.add_comm.
  reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.replace',
  },
  ['f_equal'] = {
    kind = 'tactic',
    syntax = 'f_equal',
    summary = 'Reduces `f a = f b` to `a = b`, or one goal per differing argument.',
    example = [[
Lemma feq_ex : forall a b : nat, a = b -> S a = S b.
Proof.
  intros a b h. f_equal. exact h.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.f_equal',
  },
  ['congruence'] = {
    kind = 'tactic',
    syntax = 'congruence\ncongruence n',
    summary = 'Decides goals following from equalities in the context by congruence closure, also using constructor injectivity.',
    example = [[
Lemma cong_ex : forall (f : nat -> nat) (a b : nat), a = b -> f a = f b.
Proof.
  intros f a b h. congruence.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/logic.html#coq:tacn.congruence',
  },
  ['subst'] = {
    kind = 'tactic',
    syntax = 'subst ident ...\nsubst',
    summary = 'Uses a hypothesis `x = t` to replace the variable `x` by `t` everywhere, and drops both.',
    details = 'With no argument it substitutes every such hypothesis it can.',
    example = [[
From Stdlib Require Import Arith.

Lemma subst_ex : forall a b : nat, a = b -> b + 0 = a.
Proof.
  intros a b h. subst. apply Nat.add_0_r.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.subst',
  },
  ['unfold'] = {
    kind = 'tactic',
    syntax = 'unfold qualid, ...\nunfold qualid at occurrences\nunfold qualid in ident',
    summary = 'Replaces a constant with its body, once, everywhere or at chosen occurrences.',
    example = [[
Definition twice (n : nat) := n + n.

Lemma unfold_ex : twice 2 = 4.
Proof.
  unfold twice. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.unfold',
  },
  ['fold'] = {
    kind = 'tactic',
    syntax = 'fold term ...',
    summary = "Does the reverse of `unfold`: replaces occurrences of a constant's body with the constant.",
    example = [[
Definition twice (n : nat) := n + n.

Lemma fold_ex : forall n : nat, n + n = twice n.
Proof.
  intros n. fold (twice n). reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.fold',
  },
  ['simpl'] = {
    kind = 'tactic',
    syntax = 'simpl\nsimpl qualid\nsimpl pattern\nsimpl in ident',
    summary = 'Reduces the goal where a function applied to a constructor can be computed, and folds back where it can.',
    details = 'Unfolds recursive functions when an argument becomes a constructor. It often leaves a messy result; try `cbn` for a cleaner one. `Arguments f : simple never` stops it.',
    example = [[
Lemma simpl_ex : forall n : nat, 0 + n = n.
Proof.
  intros n. simpl. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.simpl',
  },
  ['cbn'] = {
    kind = 'tactic',
    syntax = 'cbn\ncbn [ident ...]\ncbn in ident',
    summary = 'Like `simpl`, but behaves more predictably and unfolds fewer things.',
    details = 'Based on lazy evaluation.',
    example = [[
Lemma cbn_ex : forall n : nat, S n + 1 = S (n + 1).
Proof.
  intros n. cbn. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.cbn',
  },
  ['cbv'] = {
    kind = 'tactic',
    syntax = 'cbv flags\ncbv [ident ...]\ncbv -[ident ...]',
    summary = 'Call-by-value evaluation with chosen reduction flags (`beta`, `delta`, `iota`, `zeta`).',
    details = 'Without flags it does everything. `delta [f]` unfolds only `f`; `-[f]` unfolds everything but `f`.',
    example = [[
Lemma cbv_ex : 3 * 4 = 12.
Proof.
  cbv. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.cbv',
  },
  ['lazy'] = {
    kind = 'tactic',
    syntax = 'lazy flags\nlazy [ident ...]',
    summary = 'Lazy evaluation with the same flags as `cbv`.',
    details = 'Evaluates arguments only when needed.',
    example = [[
Lemma lazy_ex : (fun n => n + 1) 2 = 3.
Proof.
  lazy. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.lazy',
  },
  ['compute'] = {
    kind = 'tactic',
    syntax = 'compute\ncompute [ident ...]',
    summary = 'Synonym for `cbv` with all flags on: fully reduces the goal.',
    example = [[
Lemma compute_ex : 10 + 5 = 15.
Proof.
  compute. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.compute',
  },
  ['vm_compute'] = {
    kind = 'tactic',
    syntax = 'vm_compute\nvm_compute at occurrences',
    summary = 'Fully reduces the goal using the bytecode virtual machine.',
    details = 'Much faster than `cbv` on large computations. Gives no control over which constants to unfold. Opaque constants are still treated as opaque.',
    example = [[
Lemma vm_ex : 12 * 34 = 408.
Proof.
  vm_compute. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.vm_compute',
  },
  ['native_compute'] = {
    kind = 'tactic',
    syntax = 'native_compute\nnative_compute at occurrences',
    summary = 'Fully reduces the goal by compiling it to OCaml.',
    details = 'Fastest, but needs a working OCaml toolchain. Adds the native compiler to the trusted base. The compiled code is cached next to the library.',
    example = [[
Lemma native_ex : 2 + 2 = 4.
Proof.
  native_compute. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.native_compute',
  },
  ['red'] = {
    kind = 'tactic',
    syntax = 'red\nred in ident',
    summary = 'Unfolds the head constant of the goal one step to expose a product or an inductive.',
    example = [[
Definition not_zero (n : nat) := n <> 0.

Lemma red_ex : not_zero 1.
Proof.
  red. intros h. discriminate h.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.red',
  },
  ['hnf'] = {
    kind = 'tactic',
    syntax = 'hnf\nhnf in ident',
    summary = 'Reduces the goal to head normal form: the outermost redex is gone, arguments are untouched.',
    example = [[
Definition always_true := fun (n : nat) => n = n.

Lemma hnf_ex : always_true 2.
Proof.
  hnf. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.hnf',
  },
  ['change'] = {
    kind = 'tactic',
    syntax = 'change term\nchange term with term\nchange term at occurrences in ident',
    summary = 'Replaces the goal or a part of it with a convertible term.',
    details = 'Fails if they are not convertible.',
    example = [[
Lemma change_ex : 2 + 2 = 4.
Proof.
  change (4 = 4).
  reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.change',
  },
  ['pattern'] = {
    kind = 'tactic',
    syntax = 'pattern term at occurrences, ...\npattern term in ident',
    summary = 'Abstracts occurrences of a term, turning the goal into `(fun x => ...) term`.',
    details = 'Used before `apply` with a predicate.',
    example = [[
From Stdlib Require Import Arith.

Lemma pattern_ex : forall n : nat, n + 0 = n.
Proof.
  intros n.
  pattern n at 2.
  rewrite <- (Nat.add_0_r n) at 1.
  reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.pattern',
  },
  ['destruct'] = {
    kind = 'tactic',
    syntax = 'destruct term, ... as intro_pattern eqn:ident\ndestruct term in ident',
    summary = 'Case analysis on a term: one goal per constructor, with no induction hypothesis.',
    details = '`as [a | b c]` names the fields of each case. `eqn:H` keeps an equation `term = constructor` in context. If the term is not a variable, it is generalised in the goal.',
    example = [[
Lemma destruct_ex : forall b : bool, b = true \/ b = false.
Proof.
  intros b. destruct b as [|] eqn:hb.
  - left. reflexivity.
  - right. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.destruct',
  },
  ['edestruct'] = {
    kind = 'tactic',
    syntax = 'edestruct term as intro_pattern',
    summary = 'Like `destruct`, but premises of the term that cannot be inferred become existential variables.',
    example = [[
Lemma edestruct_ex : forall (P Q : nat -> Prop), (forall n, P n -> exists m, Q m) -> P 0 -> exists m, Q m.
Proof.
  intros P Q h hp.
  edestruct h as [m hm].
  - exact hp.
  - exists m. exact hm.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.edestruct',
  },
  ['induction'] = {
    kind = 'tactic',
    syntax = 'induction term as intro_pattern using term\ninduction term in ident',
    summary = 'Proves the goal by induction on a variable or term, giving one goal per constructor with induction hypotheses.',
    details = 'Hypotheses that depend on the variable are generalised automatically. Use `generalize dependent` or `in` to control that. `using` picks a custom induction principle.',
    example = [[
Lemma add_n_zero : forall n : nat, n + 0 = n.
Proof.
  induction n as [| k IH].
  - reflexivity.
  - simpl. rewrite IH. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.induction',
  },
  ['einduction'] = {
    kind = 'tactic',
    syntax = 'einduction term',
    summary = 'Like `induction`, but unresolved premises become existential variables.',
    example = [[
Lemma einduction_ex : forall n : nat, n + 0 = n.
Proof.
  intros n. einduction n as [| k IH].
  - reflexivity.
  - simpl. rewrite IH. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.einduction',
  },
  ['elim'] = {
    kind = 'tactic',
    syntax = 'elim term\nelim term using term',
    summary = 'Low-level induction: applies the eliminator and leaves goals without introducing names.',
    details = 'Hypotheses depending on the term are not generalised. Prefer `induction`, which handles that.',
    example = [[
Lemma elim_ex : forall n : nat, n + 0 = n.
Proof.
  intros n. elim n.
  - reflexivity.
  - intros k IH. simpl. rewrite IH. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.elim',
  },
  ['case'] = {
    kind = 'tactic',
    syntax = 'case term',
    summary = 'Low-level case analysis.',
    details = 'Like `destruct` with no names and no generalisation of the context.',
    example = [[
Lemma case_ex : forall b : bool, negb (negb b) = b.
Proof.
  intros b. case b.
  - reflexivity.
  - reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.case',
  },
  ['case_eq'] = {
    kind = 'tactic',
    syntax = 'case_eq term',
    summary = 'Case analysis that also adds the equation `term = constructor` as a hypothesis on each branch.',
    details = 'Mostly replaced by `destruct term eqn:H`.',
    example = [[
Lemma case_eq_ex : forall n : nat, n = 0 \/ exists k, n = S k.
Proof.
  intros n. case_eq n.
  - intros h. left. reflexivity.
  - intros k h. right. exists k. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.case_eq',
  },
  ['inversion'] = {
    kind = 'tactic',
    syntax = 'inversion ident\ninversion ident as intro_pattern\ninversion ident using ident',
    summary = 'Works out what must hold if an inductive hypothesis is true, adding the premises and equations as hypotheses.',
    details = 'Closes goals whose hypothesis has no matching constructor. Equations come out as hypotheses, and `subst` often finishes the job. `inversion_clear` removes the original.',
    example = [[
Inductive even : nat -> Prop :=
  | even_O : even 0
  | even_SS : forall n, even n -> even (S (S n)).

Lemma not_even_one : ~ even 1.
Proof.
  intros h. inversion h.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.inversion',
  },
  ['inversion_clear'] = {
    kind = 'tactic',
    syntax = 'inversion_clear ident\ninversion_clear ident as intro_pattern',
    summary = 'Like `inversion`, but clears the inverted hypothesis and substitutes the equations.',
    example = [[
Inductive even : nat -> Prop :=
  | even_O : even 0
  | even_SS : forall n, even n -> even (S (S n)).

Lemma even_inv : forall n, even (S (S n)) -> even n.
Proof.
  intros n h. inversion_clear h. assumption.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.inversion_clear',
  },
  ['injection'] = {
    kind = 'tactic',
    syntax = 'injection term as ident ...\ninjection term',
    summary = 'From `C a = C b` for a constructor `C`, derives `a = b` for each argument.',
    details = 'The new equations go to the goal as premises unless you give names with `as`.',
    example = [[
Lemma inj_ex : forall a b : nat, S a = S b -> a = b.
Proof.
  intros a b h. injection h as h2. exact h2.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.injection',
  },
  ['discriminate'] = {
    kind = 'tactic',
    syntax = 'discriminate\ndiscriminate ident',
    summary = 'Closes the goal from a hypothesis equating two different constructors, such as `0 = S n`.',
    example = [[
Lemma disc_ex : forall n : nat, S n <> 0.
Proof.
  intros n h. discriminate h.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.discriminate',
  },
  ['constructor'] = {
    kind = 'tactic',
    syntax = 'constructor\nconstructor n',
    summary = "Applies the first constructor of the goal's inductive type that fits.",
    details = '`constructor n` picks the n-th.',
    example = [[
Lemma and_true : True /\ True.
Proof.
  constructor.
  - constructor.
  - constructor.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.constructor',
  },
  ['econstructor'] = {
    kind = 'tactic',
    syntax = 'econstructor',
    summary = 'Like `constructor`, but arguments it cannot infer become existential variables.',
    example = [[
Lemma econs_ex : exists n : nat, n = 5.
Proof.
  econstructor. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.econstructor',
  },
  ['left'] = {
    kind = 'tactic',
    syntax = 'left',
    summary = 'Applies the first constructor of an inductive with exactly two constructors, such as `A \\/ B`.',
    example = [[
Lemma left_ex : forall P Q : Prop, P -> P \/ Q.
Proof.
  intros P Q hp. left. exact hp.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.left',
  },
  ['right'] = {
    kind = 'tactic',
    syntax = 'right',
    summary = 'Applies the second constructor of a two-constructor inductive, such as `A \\/ B`.',
    example = [[
Lemma right_ex : forall P Q : Prop, Q -> P \/ Q.
Proof.
  intros P Q hq. right. exact hq.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.right',
  },
  ['split'] = {
    kind = 'tactic',
    syntax = 'split\nsplit with bindings',
    summary = 'Applies the only constructor of a one-constructor inductive, such as `A /\\ B` or `<->`.',
    details = 'Gives one goal per field.',
    example = [[
Lemma split_ex : forall P Q : Prop, P -> Q -> P /\ Q.
Proof.
  intros P Q hp hq. split.
  - exact hp.
  - exact hq.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.split',
  },
  ['esplit'] = {
    kind = 'tactic',
    syntax = 'esplit',
    summary = 'Like `split`, but allows existential variables for arguments it cannot infer.',
    example = [[
Lemma esplit_ex : exists n : nat, n = 4 /\ n > 3.
Proof.
  esplit. split.
  - reflexivity.
  - auto.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.esplit',
  },
  ['exists'] = {
    kind = 'tactic',
    syntax = 'exists term, ...',
    summary = 'Gives a witness for an existential goal `exists x, P x`, leaving `P witness`.',
    details = 'As a tactic, `exists a, b` supplies several witnesses at once. Also the keyword in the term `exists x, P`.',
    example = [[
Lemma exists_ex : exists n : nat, n + 2 = 5.
Proof.
  exists 3. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.exists',
  },
  ['eexists'] = {
    kind = 'tactic',
    syntax = 'eexists',
    summary = 'Like `exists`, but leaves the witness as an existential variable to be found later by unification.',
    example = [[
Lemma eexists_ex : exists n : nat, 5 = n.
Proof.
  eexists. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.eexists',
  },
  ['dependent destruction'] = {
    kind = 'tactic',
    syntax = 'dependent destruction ident\ndependent destruction ident using term',
    summary = 'Case analysis on a hypothesis of an indexed family, handling index equations.',
    details = 'Uses `JMeq` or axiom K. Needs `From Stdlib Require Import Program.Equality.`. Useful for vectors or typed syntax.',
    example = [[
From Stdlib Require Import Program.Equality.

Inductive vec (A : Type) : nat -> Type :=
  | vnil : vec A 0
  | vcons : forall n, A -> vec A n -> vec A (S n).

Lemma vec_zero_nil : forall (A : Type) (v : vec A 0), v = vnil A.
Proof.
  intros A v. dependent destruction v. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.dependent-destruction',
  },
  ['dependent induction'] = {
    kind = 'tactic',
    syntax = 'dependent induction ident\ndependent induction ident generalizing ident ...',
    summary = 'Induction on a hypothesis of an indexed inductive type, generalising the indices for you.',
    details = 'Needs `Program.Equality`. Works well on predicates like `le` or `even` when plain `induction` loses information about the indices.',
    example = [[
From Stdlib Require Import Lia.
From Stdlib Require Import Program.Equality.

Inductive even : nat -> Prop :=
  | even_O : even 0
  | even_SS : forall n, even n -> even (S (S n)).

Lemma even_double : forall n, even (n + n).
Proof.
  induction n.
  - constructor.
  - replace (S n + S n) with (S (S (n + n))) by lia.
    constructor. assumption.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.dependent-induction',
  },
  ['decide equality'] = {
    kind = 'tactic',
    syntax = 'decide equality',
    summary = 'Proves goals `{x = y} + {x <> y}` for inductive types, when decidability is available for the components.',
    example = [[
Inductive color := Red | Green | Blue.

Definition color_eq_dec : forall x y : color, {x = y} + {x <> y}.
Proof.
  decide equality.
Defined.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.decide-equality',
  },
  ['decide'] = {
    kind = 'tactic',
    syntax = 'decide ident\ndecide ident with ident',
    summary = 'Case analysis on a decidable proposition, using the type class instance or a given decision lemma.',
    details = 'In practice most people use `destruct` on a decision procedure like `Nat.eq_dec` instead.',
    example = [[
From Stdlib Require Import Arith.

Lemma decide_ex : forall n m : nat, n = m \/ n <> m.
Proof.
  intros n m. destruct (Nat.eq_dec n m).
  - left. assumption.
  - right. assumption.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.decide',
  },
  ['inversion ... as'] = {
    kind = 'tactic',
    syntax = 'inversion ident as [ pattern | pattern ... ]',
    summary = 'Names the variables and hypotheses that `inversion` creates, one pattern per resulting case.',
    example = [[
Inductive even : nat -> Prop :=
  | even_O : even 0
  | even_SS : forall n, even n -> even (S (S n)).

Lemma even_pred : forall n, even (S (S n)) -> even n.
Proof.
  intros n h. inversion h as [| m hm eq]. exact hm.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.inversion',
  },
  ['functional induction'] = {
    kind = 'tactic',
    syntax = 'functional induction (f args)\nfunctional induction (f args) using ident',
    summary = 'Induction that follows the recursive structure of a function defined with `Function` or `Fixpoint`.',
    details = 'Needs `From Stdlib Require Import FunInd.`. One goal per branch of the function with induction hypotheses for recursive calls.',
    example = [[
From Stdlib Require Import FunInd Lia.

Function half (n : nat) : nat :=
  match n with
  | S (S k) => S (half k)
  | _ => 0
  end.

Lemma half_le : forall n, half n <= n.
Proof.
  intros n. functional induction (half n); lia.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/using/libraries/funind.html#coq:tacn.functional-induction',
  },
  ['exfalso'] = {
    kind = 'tactic',
    syntax = 'exfalso',
    summary = 'Changes the goal to `False`.',
    example = [[
Lemma exfalso_ex : forall P : Prop, False -> P.
Proof.
  intros P h. exfalso. exact h.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.exfalso',
  },
  ['contradiction'] = {
    kind = 'tactic',
    syntax = 'contradiction\ncontradiction ident',
    summary = 'Closes the goal if the context has `False`, or both `P` and `~P`, or an obviously impossible hypothesis.',
    example = [[
Lemma contr_ex : forall P Q : Prop, P -> ~ P -> Q.
Proof.
  intros P Q hp hnp. contradiction.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.contradiction',
  },
  ['contradict'] = {
    kind = 'tactic',
    syntax = 'contradict ident',
    summary = 'Proves the goal by contraposition: the goal and the named hypothesis swap places, each negated.',
    details = 'With `h : ~P` and goal `~Q`, the new goal is `Q -> P`. It also works for non-negated forms by adding or removing a `~`.',
    example = [[
Lemma contradict_ex : forall P Q : Prop, (Q -> P) -> ~ P -> ~ Q.
Proof.
  intros P Q hqp hnp. contradict hnp. apply hqp. exact hnp.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.contradict',
  },
  ['absurd'] = {
    kind = 'tactic',
    syntax = 'absurd term',
    summary = 'Proves the goal from `P` and `~P`, for the given `P`, giving two goals.',
    example = [[
Lemma absurd_ex : forall P Q : Prop, P -> ~ P -> Q.
Proof.
  intros P Q hp hnp. absurd P; assumption.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.absurd',
  },
  ['assert'] = {
    kind = 'tactic',
    syntax = 'assert (ident : type)\nassert (ident : type) by tactic\nassert (ident := term)\nassert type as intro_pattern',
    summary = 'States an intermediate fact.',
    details = 'Creates a goal to prove it, then continues with it in the context. The goal for the fact comes first; with `by` it is solved on the spot. `eassert` allows existential variables.',
    example = [[
From Stdlib Require Import Arith.

Lemma assert_ex : forall a b : nat, a + b + 0 = b + a.
Proof.
  intros a b.
  assert (h : a + b = b + a) by apply Nat.add_comm.
  rewrite Nat.add_0_r. exact h.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.assert',
  },
  ['eassert'] = {
    kind = 'tactic',
    syntax = 'eassert (ident : type)',
    summary = 'Like `assert`, but the type may contain unresolved existential variables.',
    example = [[
Lemma eassert_ex : exists n : nat, n = 3.
Proof.
  eassert (h : exists k, k = 3) by (exists 3; reflexivity).
  exact h.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.eassert',
  },
  ['enough'] = {
    kind = 'tactic',
    syntax = 'enough (ident : type)\nenough (ident : type) by tactic',
    summary = 'Like `assert`, with the goals swapped: the main goal using the fact comes first, then the proof of the fact.',
    example = [[
From Stdlib Require Import Arith.

Lemma enough_ex : forall n : nat, n * 1 = n.
Proof.
  intros n.
  enough (h : n * 1 = n + 0) by (rewrite h; apply Nat.add_0_r).
  rewrite Nat.mul_1_r. rewrite Nat.add_0_r. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.enough',
  },
  ['pose'] = {
    kind = 'tactic',
    syntax = 'pose (ident := term)\npose term',
    summary = 'Adds a local definition `ident := term` to the context without changing the goal.',
    details = 'Unlike `set`, it does not replace occurrences in the goal. `pose proof` is the one for adding a lemma as a hypothesis.',
    example = [[
From Stdlib Require Import Arith.

Lemma pose_ex : forall n : nat, n + 0 = n.
Proof.
  intros n. pose (k := n + 0). subst k. apply Nat.add_0_r.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.pose',
  },
  ['pose proof'] = {
    kind = 'tactic',
    syntax = 'pose proof term as intro_pattern',
    summary = 'Adds the term to the context as a hypothesis, usually an instantiated lemma.',
    example = [[
From Stdlib Require Import Arith.

Lemma pp_ex : forall a b : nat, a + b = b + a.
Proof.
  intros a b. pose proof (Nat.add_comm a b) as h. exact h.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.pose-proof',
  },
  ['set'] = {
    kind = 'tactic',
    syntax = 'set (ident := term) in ident\nset term as ident',
    summary = 'Introduces a local definition and replaces all occurrences of the term in the goal with the new name.',
    example = [[
From Stdlib Require Import Arith.

Lemma set_ex : forall n : nat, (n + 1) + (n + 1) = 2 * (n + 1).
Proof.
  intros n. set (m := n + 1). simpl. rewrite Nat.add_0_r. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.set',
  },
  ['remember'] = {
    kind = 'tactic',
    syntax = 'remember term as ident eqn:ident',
    summary = 'Replaces a term by a fresh variable and adds an equation `ident = term`, so the term is not lost.',
    details = 'Useful before `induction` or `destruct` on a compound term. The generated equation goes into context as `Heqx`, unless named with `eqn:`.',
    example = [[
From Stdlib Require Import Arith.

Lemma remember_ex : forall n : nat, n + 0 = n.
Proof.
  intros n. remember (n + 0) as m eqn:hm.
  rewrite Nat.add_0_r in hm. subst. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.remember',
  },
  ['generalize'] = {
    kind = 'tactic',
    syntax = 'generalize term ...\ngeneralize term at occurrences as ident',
    summary = 'Turns the given term into a universally quantified variable in the goal.',
    details = 'The opposite of `intro` for terms. Use it before `induction` to strengthen the hypothesis. `generalize dependent x` also pulls everything that depends on x.',
    example = [[
Lemma gen_ex : forall a b : nat, a = b -> b = a.
Proof.
  intros a b h. generalize h. intros h2. symmetry. exact h2.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.generalize',
  },
  ['generalize dependent'] = {
    kind = 'tactic',
    syntax = 'generalize dependent ident',
    summary = 'Reverts the variable and every hypothesis that depends on it, back into the goal.',
    example = [[
Lemma gd_ex : forall n m : nat, n = m -> m = n.
Proof.
  intros n m h. generalize dependent n.
  intros n h. symmetry. exact h.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.generalize-dependent',
  },
  ['revert'] = {
    kind = 'tactic',
    syntax = 'revert ident ...',
    summary = 'Puts hypotheses or variables back into the goal as premises.',
    details = 'The opposite of `intro`.',
    example = [[
Lemma revert_ex : forall n m : nat, n = m -> m = n.
Proof.
  intros n m h. revert h. intros h. symmetry. exact h.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.revert',
  },
  ['clear'] = {
    kind = 'tactic',
    syntax = 'clear ident ...\nclear - ident ...\nclear',
    summary = 'Removes hypotheses from the context.',
    details = '`clear - h` removes everything except `h` and what it depends on.',
    example = [[
Lemma clear_ex : forall P Q : Prop, P -> Q -> P.
Proof.
  intros P Q hp hq. clear hq. exact hp.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.clear',
  },
  ['clear dependent'] = {
    kind = 'tactic',
    syntax = 'clear dependent ident',
    summary = 'Removes a hypothesis and everything that depends on it.',
    example = [[
Lemma cd_ex : forall (n : nat) (h : n = 0), True.
Proof.
  intros n h. clear dependent n. exact I.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.clear-dependent',
  },
  ['clearbody'] = {
    kind = 'tactic',
    syntax = 'clearbody ident ...',
    summary = 'Turns a local definition `x := t` into a plain hypothesis `x : T`, forgetting the body.',
    example = [[
Lemma cb_ex : exists n : nat, n = 3.
Proof.
  pose (k := 3). clearbody k. exists 3. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.clearbody',
  },
  ['rename'] = {
    kind = 'tactic',
    syntax = 'rename ident into ident, ...',
    summary = 'Renames hypotheses or variables in the context.',
    example = [[
Lemma rename_ex : forall P : Prop, P -> P.
Proof.
  intros P H. rename H into hp. exact hp.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.rename',
  },
  ['move'] = {
    kind = 'tactic',
    syntax = 'move ident at top\nmove ident at bottom\nmove ident after ident\nmove ident before ident',
    summary = 'Reorders hypotheses in the context.',
    details = 'Only changes layout, never what is provable. In SSReflect, `move` is also a no-op placeholder used with `=>` and `:`.',
    example = [[
Lemma move_ex : forall P Q : Prop, P -> Q -> P.
Proof.
  intros P Q hp hq. move hq at top. exact hp.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.move',
  },
  ['specialize'] = {
    kind = 'tactic',
    syntax = 'specialize (ident term ...)\nspecialize (ident term ...) as ident',
    summary = 'Instantiates the universally quantified or implication hypothesis with arguments, replacing it.',
    example = [[
Lemma spec_ex : (forall n : nat, n + 0 = n) -> 3 + 0 = 3.
Proof.
  intros h. specialize (h 3). exact h.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.specialize',
  },
  ['cut'] = {
    kind = 'tactic',
    syntax = 'cut term',
    summary = 'Turns goal `B` into `A -> B` and `A`.',
    details = 'A lower-level `assert`.',
    example = [[
Lemma cut_ex : forall P Q : Prop, P -> (P -> Q) -> Q.
Proof.
  intros P Q hp f. cut P.
  - exact f.
  - exact hp.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.cut',
  },
  ['instantiate'] = {
    kind = 'tactic',
    syntax = 'instantiate (ident := term)\ninstantiate (n := term)',
    summary = 'Sets an existential variable to a given term.',
    example = [[
Lemma inst_ex : exists n : nat, n = 5.
Proof.
  eexists ?[w]. instantiate (w := 5). reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.instantiate',
  },
  ['evar'] = {
    kind = 'tactic',
    syntax = 'evar (ident : type)',
    summary = 'Adds a fresh existential variable of the given type to the context.',
    example = [[
Lemma evar_ex : True.
Proof.
  evar (n : nat). exact I.
  Unshelve. exact 0.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.evar',
  },
  ['auto'] = {
    kind = 'tactic',
    syntax = 'auto\nauto n\nauto with db ...\nauto using term, ...',
    summary = 'Tries to close the goal by chaining hints and hypotheses to a fixed depth, with backtracking.',
    details = 'Never leaves subgoals. Uses the `core` database plus any named with `with`. Default depth is 5. If it cannot finish, it leaves the goal unchanged. `eauto` also handles existential variables.',
    example = [[
Lemma auto_ex : forall P Q : Prop, P -> Q -> P /\ Q.
Proof. auto. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/auto.html#coq:tacn.auto',
  },
  ['eauto'] = {
    kind = 'tactic',
    syntax = 'eauto\neauto n\neauto with db ...',
    summary = 'Like `auto`, but may introduce existential variables, so it can use hints like `le_trans`.',
    example = [[
From Stdlib Require Import Arith.

Lemma eauto_ex : forall a b c : nat, a <= b -> b <= c -> a <= c.
Proof.
  intros a b c h1 h2. eauto using Nat.le_trans.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/auto.html#coq:tacn.eauto',
  },
  ['trivial'] = {
    kind = 'tactic',
    syntax = 'trivial\ntrivial with db ...',
    summary = 'A cheaper `auto` limited to depth 0: only `assumption`, `reflexivity`, and hints that need no further goals.',
    example = [[
Lemma trivial_ex : forall n : nat, n = n.
Proof. trivial. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/auto.html#coq:tacn.trivial',
  },
  ['easy'] = {
    kind = 'tactic',
    syntax = 'easy',
    summary = 'Closes easy goals using a mix of trivial steps: `reflexivity`, `assumption`, `contradiction`, simple intros and splits.',
    details = 'Fails if it cannot close the goal completely. `now tac` is `tac; easy`.',
    example = [[
Lemma easy_ex : forall P Q : Prop, P /\ Q -> Q /\ P.
Proof. easy. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/auto.html#coq:tacn.easy',
  },
  ['now'] = {
    kind = 'tactic',
    syntax = 'now tactic',
    summary = 'Runs a tactic and then `easy`, failing if the goal is not closed.',
    example = [[
From Stdlib Require Import Arith.

Lemma now_ex : forall n : nat, n + 0 = n.
Proof. intros n. now rewrite Nat.add_0_r. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/auto.html#coq:tacn.now',
  },
  ['tauto'] = {
    kind = 'tactic',
    syntax = 'tauto',
    summary = 'Decides propositional logic goals built from `->`, `/\\`, `\\/`, `~`, `<->`, `True` and `False`.',
    details = 'Intuitionistic, so it cannot do excluded middle. It also fails on goals needing quantifiers. See `intuition` and `firstorder`.',
    example = [[
Lemma tauto_ex : forall P Q R : Prop, (P -> Q) -> (Q -> R) -> P -> R.
Proof. tauto. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/logic.html#coq:tacn.tauto',
  },
  ['intuition'] = {
    kind = 'tactic',
    syntax = 'intuition\nintuition tactic',
    summary = 'Applies the propositional part of `tauto` and then runs a tactic (default `auto with *`) on what remains.',
    example = [[
Lemma intuition_ex : forall (P : nat -> Prop) n, P n /\ n = 0 -> P 0.
Proof. intros P n h. intuition. subst. assumption. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/logic.html#coq:tacn.intuition',
  },
  ['firstorder'] = {
    kind = 'tactic',
    syntax = 'firstorder\nfirstorder tactic\nfirstorder using term ...\nfirstorder with db ...',
    summary = 'Proof search for first-order logic with quantifiers, using hypotheses and hint databases.',
    example = [[
Lemma firstorder_ex : forall (P Q : nat -> Prop), (forall n, P n -> Q n) -> (exists n, P n) -> exists n, Q n.
Proof. firstorder. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/logic.html#coq:tacn.firstorder',
  },
  ['lia'] = {
    kind = 'tactic',
    syntax = 'lia',
    summary = 'Decides linear integer arithmetic over `nat`, `Z` and `N` using hypotheses in the context.',
    details = 'Needs `From Stdlib Require Import Lia.`. Handles `+`, `-`, `*` by constants, `<`, `<=`, `=`, `/` and `mod` by constants. Fails on real nonlinear terms; try `nia`.',
    example = [[
From Stdlib Require Import Lia.

Lemma lia_ex : forall a b : nat, a < b -> a + 1 <= b.
Proof. intros a b h. lia. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/micromega.html#coq:tacn.lia',
  },
  ['nia'] = {
    kind = 'tactic',
    syntax = 'nia',
    summary = 'Like `lia`, but also tries to handle products of variables by case analysis and extra hints.',
    example = [[
From Stdlib Require Import Lia.

Lemma nia_ex : forall a b : nat, 0 <= a * b.
Proof. intros a b. nia. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/micromega.html#coq:tacn.nia',
  },
  ['lra'] = {
    kind = 'tactic',
    syntax = 'lra',
    summary = 'Decides linear arithmetic over ordered fields such as `R` and `Q`.',
    details = 'Needs `From Stdlib Require Import Lra.`. For `R` also import `Reals`. Nonlinear goals fail, use `nra`.',
    example = [[
From Stdlib Require Import Reals Lra.
Open Scope R_scope.

Lemma lra_ex : forall x y : R, x < y -> x < (x + y) / 2 + (y - x) / 2.
Proof. intros x y h. lra. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/micromega.html#coq:tacn.lra',
  },
  ['nra'] = {
    kind = 'tactic',
    syntax = 'nra',
    summary = 'Like `lra`, but also multiplies hypotheses to prove some nonlinear goals.',
    example = [[
From Stdlib Require Import Reals Lra.
Open Scope R_scope.

Lemma nra_ex : forall x : R, 0 <= x * x.
Proof. intros x. nra. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/micromega.html#coq:tacn.nra',
  },
  ['omega'] = {
    kind = 'tactic',
    syntax = 'omega',
    summary = 'Removed in Coq 8.14.',
    details = 'Use `lia` instead. It was the old Presburger arithmetic tactic. `lia` is a superset and keeps the same syntax for most goals.',
    example = [[
From Stdlib Require Import Lia.

Lemma omega_replacement : forall n : nat, n < 5 -> n < 10.
Proof. intros n h. lia. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/micromega.html#coq:tacn.lia',
  },
  ['ring'] = {
    kind = 'tactic',
    syntax = 'ring\nring [term ...]',
    summary = 'Proves equalities in commutative (semi)rings by normalising both sides to polynomials.',
    example = [[
From Stdlib Require Import Arith Ring.

Lemma ring_ex : forall a b : nat, (a + b) * (a + b) = a * a + 2 * a * b + b * b.
Proof. intros a b. ring. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/ring.html#coq:tacn.ring',
  },
  ['field'] = {
    kind = 'tactic',
    syntax = 'field\nfield [term ...]',
    summary = 'Like `ring` for fields: proves equations that involve division, and leaves non-zero side conditions.',
    example = [[
From Stdlib Require Import Reals Field.
Open Scope R_scope.

Lemma field_ex : forall x : R, x <> 0 -> x / x = 1.
Proof. intros x h. field. exact h. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/ring.html#coq:tacn.field',
  },
  ['repeat'] = {
    kind = 'tactical',
    syntax = 'repeat tactic',
    summary = 'Runs a tactic over and over until it fails or makes no progress.',
    details = 'Never fails itself. Applied to every subgoal produced. Be careful: a tactic that never fails and never stops makes this loop forever.',
    example = [[
Lemma repeat_ex : True /\ True /\ True.
Proof. repeat split; exact I. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.repeat',
  },
  ['try'] = {
    kind = 'tactical',
    syntax = 'try tactic',
    summary = 'Runs a tactic and does nothing if it fails.',
    details = 'Same as `tactic || idtac`.',
    example = [[
Lemma try_ex : forall n : nat, n = n.
Proof. intros n. try discriminate. reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.try',
  },
  ['do'] = {
    kind = 'tactical',
    syntax = 'do n tactic',
    summary = 'Runs a tactic exactly n times in a row.',
    details = 'Fails if it fails before the count.',
    example = [[
Lemma do_ex : forall a b c : nat, a = a /\ b = b /\ c = c.
Proof. intros. do 2 split; reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.do',
  },
  ['first'] = {
    kind = 'tactical',
    syntax = 'first [ tactic | tactic | ... ]',
    summary = 'Tries each tactic from the left and uses the first one that succeeds.',
    details = 'Unlike `||`, a tactic that succeeds with no progress still counts. If all fail, it fails.',
    example = [[
Lemma first_ex : forall P Q : Prop, P -> Q -> P.
Proof. intros P Q hp hq. first [ exact hq | exact hp ]. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.first',
  },
  ['solve'] = {
    kind = 'tactical',
    syntax = 'solve [ tactic | ... ]',
    summary = 'Succeeds only if one of the tactics closes the goal completely.',
    example = [[
From Stdlib Require Import Arith.

Lemma solve_ex : forall n : nat, n + 0 = n.
Proof. intros n. solve [ reflexivity | apply Nat.add_0_r ]. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.solve',
  },
  ['idtac'] = {
    kind = 'tactical',
    syntax = 'idtac\nidtac "message"',
    summary = 'Does nothing and succeeds.',
    details = 'With a string it prints the message, which makes it a debug print.',
    example = [[
Lemma idtac_ex : True.
Proof. idtac "checking". exact I. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.idtac',
  },
  ['fail'] = {
    kind = 'tactical',
    syntax = 'fail\nfail n\nfail "message"',
    summary = 'Always fails.',
    details = 'With `n` it fails out of n enclosing `match` or `first` levels.',
    example = [[
Lemma fail_ex : True.
Proof. try fail. exact I. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.fail',
  },
  ['progress'] = {
    kind = 'tactical',
    syntax = 'progress tactic',
    summary = 'Runs a tactic and fails if it did not change the goal.',
    details = 'Used inside `repeat` to stop on no-ops: `repeat progress simpl`.',
    example = [[
Lemma progress_ex : 1 + 1 = 2.
Proof. progress simpl. reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.progress',
  },
  ['abstract'] = {
    kind = 'tactical',
    syntax = 'abstract tactic\nabstract tactic using ident',
    summary = 'Runs a tactic and turns its result into a separate opaque lemma, keeping the main proof term small.',
    example = [[
Lemma abstract_ex : forall n : nat, n + 0 = n.
Proof.
  intros n. abstract (induction n; simpl; auto).
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:tacn.abstract',
  },
  ['refine'] = {
    kind = 'tactic',
    syntax = 'refine term',
    summary = 'Gives a proof term with holes `_` which become new goals.',
    details = 'A flexible `exact`. Holes that Rocq can infer are filled in. `?[name]` names a hole. `refine` fails if holes stay unresolved with unresolved typeclass or evars it cannot make into goals.',
    example = [[
Lemma refine_ex : forall P Q : Prop, P -> Q -> P /\ Q.
Proof.
  intros P Q hp hq. refine (conj _ _).
  - exact hp.
  - exact hq.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.refine',
  },
  ['unshelve'] = {
    kind = 'tactic',
    syntax = 'unshelve tactic',
    summary = 'Runs a tactic and then turns the goals it shelved into regular goals at the front.',
    example = [[
Lemma unshelve_ex : exists n : nat, n = 3.
Proof.
  unshelve eexists.
  - exact 3.
  - reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:tacn.unshelve',
  },
  ['shelve'] = {
    kind = 'tactic',
    syntax = 'shelve\nshelve_unifiable',
    summary = 'Moves the current goal to the shelf, to be solved later by unification or after the other goals.',
    example = [[
Lemma shelve_ex : 1 = 1 /\ 2 = 2.
Proof.
  split.
  - shelve.
  - reflexivity.
  Unshelve. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:tacn.shelve',
  },
  ['give_up'] = {
    kind = 'tactic',
    syntax = 'give_up',
    summary = 'Removes the current goal and adds a hole for it that makes `Qed` fail.',
    details = 'The proof can only be `Admitted`.',
    example = [[
Lemma give_up_ex : 1 = 1 /\ 0 = 1.
Proof.
  split.
  - reflexivity.
  - give_up.
Admitted.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:tacn.give_up',
  },
  ['admit'] = {
    kind = 'tactic',
    syntax = 'admit',
    summary = 'Closes the current goal as an assumption without a proof.',
    details = 'The proof must end in `Admitted`.',
    example = [[
Lemma admit_ex : 1 = 1 /\ 0 = 1.
Proof.
  split.
  - reflexivity.
  - admit.
Admitted.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:tacn.admit',
  },
  ['all:'] = {
    kind = 'tactical',
    syntax = 'all: tactic',
    summary = 'Runs a tactic on every open goal.',
    details = 'A goal selector, written before the tactic. Other selectors: `1:`, `2-3:`, `!:` (exactly one goal), `par:` (in parallel), `last:`, `only n:`.',
    example = [[
Lemma all_ex : True /\ True.
Proof. split. all: exact I. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.…-:-…-(goal-selector)',
  },
  [';'] = {
    kind = 'tactical',
    syntax = 'tactic ; tactic\ntactic ; [ tactic | tactic | ... ]',
    summary = 'Runs the first tactic and then the second on every goal it produced.',
    details = 'With brackets, one tactic per goal. Not the same as the full stop. `t1; t2` applies `t2` to each subgoal of `t1`.',
    example = [[
Lemma semicolon_ex : True /\ True /\ True.
Proof. repeat split; exact I. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.ltac-seq',
  },
  ['||'] = {
    kind = 'tactical',
    syntax = 'tactic || tactic',
    summary = 'Runs the first tactic.',
    details = 'If it fails or makes no progress, runs the second. Unlike `first`, a no-op counts as failure. Use `try (t1 || t2)` if either might not apply.',
    example = [[
Lemma orelse_ex : forall P Q : Prop, P -> Q -> P.
Proof. intros P Q hp hq. exact hq || exact hp. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.||-(first-tactic-making-progress)',
  },
  ['-'] = {
    kind = 'tactical',
    syntax = '- tactic\n  ...',
    summary = 'Bullet.',
    details = 'Focuses the first goal and requires it be fully proved before the bullet ends. Bullets nest in the order `-`, `+`, `*`, then `--`, `++`, `**`. Rocq errors if the goal is not closed.',
    example = [[
Lemma bullet_ex : True /\ True.
Proof.
  split.
  - exact I.
  - exact I.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:tacn.bullet-(--+-*)',
  },
  ['+'] = {
    kind = 'tactical',
    syntax = '+ tactic\n  ...',
    summary = 'Bullet, used for the second level of nesting after `-`.',
    details = 'In tactic position, `t1 + t2` is also backtracking choice: try `t1`, and if later tactics fail, try `t2`.',
    example = [[
Lemma plus_bullet_ex : (True /\ True) /\ True.
Proof.
  split.
  - split.
    + exact I.
    + exact I.
  - exact I.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:tacn.bullet-(--+-*)',
  },
  ['*'] = {
    kind = 'tactical',
    syntax = '* tactic\n  ...',
    summary = 'Bullet, used for the third level of nesting after `-` and `+`.',
    example = [[
Lemma star_bullet_ex : ((True /\ True) /\ True) /\ True.
Proof.
  split.
  - split.
    + split.
      * exact I.
      * exact I.
    + exact I.
  - exact I.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:tacn.bullet-(--+-*)',
  },
  ['{'] = {
    kind = 'tactical',
    syntax = '{ tactic ... }',
    summary = 'Focuses the first goal.',
    details = 'The block must prove it completely, and the closing brace ends it. Can be prefixed by a number, `2: {`, to choose the goal. Handy when bullets feel heavy.',
    example = [[
Lemma brace_ex : True /\ True.
Proof.
  split.
  { exact I. }
  { exact I. }
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:tacn.{',
  },
  ['}'] = {
    kind = 'tactical',
    syntax = '}',
    summary = 'Ends a block started by `{`.',
    details = 'The focused goal must be solved.',
    example = [[
Lemma close_brace_ex : True /\ True.
Proof.
  split.
  { exact I. }
  exact I.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:tacn.}',
  },
  ['match goal'] = {
    kind = 'tactical',
    syntax = 'match goal with\n| [ hyps |- concl ] => tactic\n| ...\nend',
    summary = 'Chooses a tactic by matching the hypotheses and conclusion of the goal against patterns.',
    details = 'Hypothesis patterns look like `h : ?T`. Patterns use `?x` for pattern variables and `_` for holes. The first matching rule whose tactic succeeds wins. A failing tactic moves on to the next hypothesis or rule.',
    example = [[
Ltac use_hyp :=
  match goal with
  | h : ?P |- ?P => exact h
  end.

Lemma mg_ex : forall P Q : Prop, P -> Q -> Q.
Proof. intros P Q hp hq. use_hyp. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.match-goal',
  },
  ['lazymatch'] = {
    kind = 'tactical',
    syntax = 'lazymatch goal with | [ ... |- ... ] => tactic ... end\nlazymatch term with pattern => tactic end',
    summary = 'Like `match`, but it commits to the first rule whose pattern matches.',
    details = 'If its tactic fails, the whole match fails.',
    example = [[
Ltac is_and :=
  lazymatch goal with
  | |- _ /\ _ => idtac "conjunction"
  | _ => idtac "something else"
  end.

Lemma lm_ex : True /\ True.
Proof. is_and. split; exact I. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.lazymatch',
  },
  ['multimatch'] = {
    kind = 'tactical',
    syntax = 'multimatch goal with | [ ... |- ... ] => tactic ... end\nmultimatch term with pattern => tactic end',
    summary = 'Like `match`, but offers every successful rule as an alternative, so later failures backtrack into it.',
    example = [[
Lemma mm_ex : forall P Q : Prop, P -> Q -> Q.
Proof.
  intros P Q hp hq.
  multimatch goal with
  | h : _ |- _ => exact h
  end.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.multimatch',
  },
  ['match'] = {
    kind = 'term',
    syntax = 'match term as ident in pattern return type with\n| pattern => term\n| ...\nend',
    summary = 'Destructs a value and returns a result per constructor.',
    details = 'All constructors must be covered. The `as`, `in` and `return` parts let the result type depend on the matched value. In Ltac, `match` is a different construct that matches terms or goals against patterns.',
    example = [[
Definition is_zero (n : nat) : bool :=
  match n with
  | 0 => true
  | S _ => false
  end.

Compute is_zero 0.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/variants.html#grammar-token-term_match',
  },
  ['fresh'] = {
    kind = 'tactical',
    syntax = 'fresh\nfresh "prefix"\nfresh ident ...',
    summary = 'Generates a hypothesis name not already used in the goal.',
    details = 'Used inside Ltac with `intro`.',
    example = [[
Ltac intro_fresh := let h := fresh "H" in intro h.

Lemma fresh_ex : forall P : Prop, P -> P.
Proof. intros P. intro_fresh. assumption. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.fresh',
  },
  ['typeclasses eauto'] = {
    kind = 'tactic',
    syntax = 'typeclasses eauto\ntypeclasses eauto with db ...\ntypeclasses eauto n',
    summary = 'Runs type class resolution on the goal with the instance database, as `auto`/`eauto` would with hints.',
    example = [[
Class Inhab (A : Type) := inhab : A.
Instance inhab_nat : Inhab nat := 0.

Goal Inhab nat.
Proof. typeclasses eauto. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/type-classes.html#coq:tacn.typeclasses-eauto',
  },
  ['decompose'] = {
    kind = 'tactic',
    syntax = 'decompose [ind ...] term\ndecompose record term\ndecompose sum term',
    summary = 'Recursively takes apart a hypothesis built from the listed inductive types such as `/\\`, `\\/` and `exists`.',
    example = [[
Lemma decompose_ex : forall P Q R : Prop, P /\ (Q /\ R) -> R.
Proof.
  intros P Q R h. decompose [and] h. assumption.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.decompose',
  },
  ['simplify_eq'] = {
    kind = 'tactic',
    syntax = 'simplify_eq term',
    summary = 'Chooses between `discriminate` and `injection` as appropriate for an equation of constructors.',
    example = [[
Lemma se_ex : forall a b : nat, S a = S b -> a = b.
Proof.
  intros a b h. simplify_eq h. intros. assumption.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.simplify_eq',
  },
  ['autorewrite'] = {
    kind = 'tactic',
    syntax = 'autorewrite with db ...\nautorewrite with db in ident',
    summary = 'Rewrites with all equations of the given databases until nothing changes.',
    example = [[
From Stdlib Require Import Arith.

Create Rewrite HintDb simp_nat.
Hint Rewrite Nat.add_0_r : simp_nat.

Lemma ar_ex : forall n : nat, n + 0 + 0 = n.
Proof. intros n. autorewrite with simp_nat. reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/auto.html#coq:tacn.autorewrite',
  },
  ['autounfold'] = {
    kind = 'tactic',
    syntax = 'autounfold with db ...\nautounfold with db in ident',
    summary = 'Unfolds all constants registered with `Hint Unfold` in the given databases.',
    example = [[
Definition double (n : nat) := n + n.
Create HintDb unfold_db.
Hint Unfold double : unfold_db.

Lemma au_ex : double 2 = 4.
Proof. autounfold with unfold_db. reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/auto.html#coq:tacn.autounfold',
  },
  ['assert_fails'] = {
    kind = 'tactical',
    syntax = 'assert_fails tactic',
    summary = 'Succeeds, doing nothing, if the tactic fails.',
    details = 'Fails if the tactic succeeds.',
    example = [[
Lemma af_ex : 1 = 1.
Proof. assert_fails discriminate. reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.assert_fails',
  },
  ['assert_succeeds'] = {
    kind = 'tactical',
    syntax = 'assert_succeeds tactic',
    summary = 'Succeeds, doing nothing, if the tactic would succeed.',
    details = "The tactic's effects are discarded.",
    example = [[
Lemma as_ex : 1 = 1.
Proof. assert_succeeds reflexivity. reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.assert_succeeds',
  },
  ['tryif'] = {
    kind = 'tactical',
    syntax = 'tryif tactic then tactic else tactic',
    summary = 'Runs the first tactic.',
    details = 'If it succeeds, runs the second, otherwise the third.',
    example = [[
Lemma tryif_ex : 1 = 1.
Proof. tryif discriminate then idtac else reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.tryif',
  },
  ['once'] = {
    kind = 'tactical',
    syntax = 'once tactic',
    summary = 'Runs a tactic and keeps only its first result, so it cannot be backtracked into.',
    example = [[
Lemma once_ex : True.
Proof. once (exact I). Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.once',
  },
  ['exactly_once'] = {
    kind = 'tactical',
    syntax = 'exactly_once tactic',
    summary = 'Runs a tactic and fails if it has no result or more than one.',
    example = [[
Lemma eo_ex : True.
Proof. exactly_once (exact I). Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.exactly_once',
  },
  ['time'] = {
    kind = 'tactical',
    syntax = 'time "label" tactic',
    summary = 'Runs a tactic and prints how long it took.',
    example = [[
Lemma time_ex : 1 + 1 = 2.
Proof. time reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.time',
  },
  ['timeout'] = {
    kind = 'tactical',
    syntax = 'timeout n tactic',
    summary = 'Runs a tactic and fails if it takes more than n seconds.',
    example = [[
Lemma timeout_ex : 1 + 1 = 2.
Proof. timeout 5 reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.timeout',
  },
  ['let'] = {
    kind = 'term',
    syntax = "let ident := term in term\nlet '(x, y) := term in term",
    summary = 'Binds a local name in a term.',
    details = 'In Ltac, `let x := tac in ...` binds a tactic result. In Gallina, `let (a, b) := p in ...` destructs a pair or record. It is unfolded by `zeta` reduction and can be seen in goals as `let`.',
    example = [[
Definition area (w h : nat) : nat :=
  let a := w * h in
  a + a.

Compute area 3 4.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/definitions.html#grammar-token-term_let',
  },
  ['fix'] = {
    kind = 'tactic',
    syntax = 'fix ident n\nfix ident n with (ident binders {struct ident} : type)',
    summary = 'Starts a proof by structural recursion on the n-th argument.',
    details = 'The goal gets itself as a hypothesis. The guard check runs at `Qed`. In practice `induction` is easier. In terms, `fix` writes an anonymous recursive function.',
    example = [[
Lemma fix_ex : forall n : nat, n + 0 = n.
Proof.
  fix self 1.
  intros n. destruct n as [| k].
  - reflexivity.
  - simpl. rewrite (self k). reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.fix',
  },
  ['cofix'] = {
    kind = 'tactic',
    syntax = 'cofix ident',
    summary = 'Starts a proof by coinduction: the goal gets itself as a hypothesis, usable only under a constructor.',
    details = 'In terms, `cofix` writes an anonymous corecursive definition.',
    example = [[
CoInductive stream : Type := Cons : nat -> stream -> stream.

Definition zeros : stream.
Proof.
  cofix self. exact (Cons 0 self).
Defined.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.cofix',
  },
  ['simple induction'] = {
    kind = 'tactic',
    syntax = 'simple induction ident',
    summary = 'A basic induction that does not introduce hypotheses or generalise anything.',
    example = [[
Lemma si_ex : forall n : nat, 0 + n = n.
Proof.
  simple induction n.
  - reflexivity.
  - intros k IH. simpl. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.simple-induction',
  },
  ['simple destruct'] = {
    kind = 'tactic',
    syntax = 'simple destruct ident',
    summary = 'Case analysis on a variable that does not introduce names for the new variables.',
    example = [[
Lemma sd_ex : forall b : bool, b = true \/ b = false.
Proof.
  simple destruct b.
  - left. reflexivity.
  - right. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.simple-destruct',
  },
  ['ecase'] = {
    kind = 'tactic',
    syntax = 'ecase term',
    summary = 'Like `case`, but unresolved premises become existential variables.',
    example = [[
Lemma ecase_ex : forall b : bool, b = true \/ b = false.
Proof.
  intros b. ecase b.
  - left. reflexivity.
  - right. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.ecase',
  },
  ['eelim'] = {
    kind = 'tactic',
    syntax = 'eelim term',
    summary = 'Like `elim`, but unresolved premises become existential variables.',
    example = [[
From Stdlib Require Import Arith.

Lemma eelim_ex : forall n : nat, 0 <= n.
Proof.
  intros n. eelim n.
  - apply Nat.le_refl.
  - intros k IH. apply Nat.le_0_l.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.eelim',
  },
  ['eleft'] = {
    kind = 'tactic',
    syntax = 'eleft',
    summary = 'Like `left`, but allows existential variables.',
    example = [[
Lemma eleft_ex : forall P Q : Prop, P -> P \/ Q.
Proof.
  intros P Q hp. eleft. exact hp.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.eleft',
  },
  ['eright'] = {
    kind = 'tactic',
    syntax = 'eright',
    summary = 'Like `right`, but allows existential variables.',
    example = [[
Lemma eright_ex : forall P Q : Prop, Q -> P \/ Q.
Proof.
  intros P Q hq. eright. exact hq.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.eright',
  },
  ['epose'] = {
    kind = 'tactic',
    syntax = 'epose (ident := term)',
    summary = 'Like `pose`, but the term may contain existential variables.',
    example = [[
Lemma epose_ex : True.
Proof.
  epose (n := _ : nat). exact I.
  Unshelve. exact 0.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.epose',
  },
  ['epose proof'] = {
    kind = 'tactic',
    syntax = 'epose proof term as intro_pattern',
    summary = 'Like `pose proof`, but missing arguments of the term become existential variables.',
    example = [[
From Stdlib Require Import Arith.

Lemma epp_ex : forall a b : nat, a <= b -> a <= b + 1.
Proof.
  intros a b h. epose proof (Nat.le_trans _ _ _ h) as h2.
  apply h2. apply Nat.le_add_r.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.epose-proof',
  },
  ['eset'] = {
    kind = 'tactic',
    syntax = 'eset (ident := term)',
    summary = 'Like `set`, but the term may contain existential variables.',
    example = [[
Lemma eset_ex : True.
Proof.
  eset (n := _ : nat). exact I.
  Unshelve. exact 0.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.eset',
  },
  ['eremember'] = {
    kind = 'tactic',
    syntax = 'eremember term as ident',
    summary = 'Like `remember`, but the term may contain existential variables.',
    example = [[
Lemma erem_ex : forall n : nat, n = n.
Proof.
  intros n. eremember (n + 0) as m. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.eremember',
  },
  ['eenough'] = {
    kind = 'tactic',
    syntax = 'eenough (ident : type)',
    summary = 'Like `enough`, but the type may contain existential variables.',
    example = [[
Lemma eenough_ex : exists n : nat, n = 2.
Proof.
  eenough (h : 2 = 2) by (exists 2; exact h).
  reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.eenough',
  },
  ['ediscriminate'] = {
    kind = 'tactic',
    syntax = 'ediscriminate term',
    summary = 'Like `discriminate`, but allows existential variables in the hypothesis.',
    example = [[
Lemma edisc_ex : forall n : nat, S n = 0 -> False.
Proof.
  intros n h. ediscriminate h.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.ediscriminate',
  },
  ['einjection'] = {
    kind = 'tactic',
    syntax = 'einjection term',
    summary = 'Like `injection`, but allows existential variables in the hypothesis.',
    example = [[
Lemma einj_ex : forall a b : nat, S a = S b -> a = b.
Proof.
  intros a b h. einjection h as h2. exact h2.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.einjection',
  },
  ['change_no_check'] = {
    kind = 'tactic',
    syntax = 'change_no_check term',
    summary = 'Like `change`, but skips the conversion check.',
    details = 'The kernel catches wrong uses at `Qed`.',
    example = [[
Lemma cnc_ex : 2 + 2 = 4.
Proof.
  change_no_check (4 = 4). reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.change_no_check',
  },
  ['with_strategy'] = {
    kind = 'tactical',
    syntax = 'with_strategy level [ident ...] tactic',
    summary = 'Runs a tactic with the unfolding strategy of the listed constants set to a given level.',
    example = [[
Definition sq (n : nat) := n * n.

Lemma ws_ex : sq 2 = 4.
Proof.
  with_strategy transparent [sq] reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.with_strategy',
  },
  ['now_show'] = {
    kind = 'tactic',
    syntax = 'now_show type',
    summary = 'Checks that the goal is convertible with the given type, as documentation inside a proof.',
    example = [[
Lemma ns_ex : 1 + 1 = 2.
Proof.
  now_show (2 = 2). reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.now_show',
  },
  ['unify'] = {
    kind = 'tactic',
    syntax = 'unify term term\nunify term term with ident',
    summary = 'Succeeds if the two terms unify, instantiating existential variables, and fails otherwise.',
    example = [[
Lemma unify_ex : exists n : nat, n = 4.
Proof.
  eexists. match goal with |- ?a = ?b => unify a b end. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.unify',
  },
  ['constr_eq'] = {
    kind = 'tactic',
    syntax = 'constr_eq term term',
    summary = 'Succeeds if the two terms are syntactically equal.',
    details = 'Compares universes, so not the same as conversion.',
    example = [[
Lemma ce_ex : forall n : nat, n = n.
Proof.
  intros n. constr_eq n n. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.constr_eq',
  },
  ['is_var'] = {
    kind = 'tactic',
    syntax = 'is_var term',
    summary = 'Succeeds if the term is a local variable of the context.',
    example = [[
Lemma iv_ex : forall n : nat, n = n.
Proof.
  intros n. is_var n. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.is_var',
  },
  ['type of'] = {
    kind = 'tactical',
    syntax = 'type of term',
    summary = 'In Ltac, gives the type of a term, for use in `let` or `match`.',
    example = [[
Ltac show_type h := let t := type of h in idtac t.

Lemma tof_ex : forall n : nat, n = n -> True.
Proof. intros n h. show_type h. exact I. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.type-of',
  },
  ['context'] = {
    kind = 'tactical',
    syntax = 'context ident [ term ]',
    summary = 'In a `match` pattern, matches a term that contains the given subterm somewhere inside it.',
    example = [[
Ltac find_plus :=
  match goal with
  | |- context [ ?a + ?b ] => idtac "found" a b
  end.

Lemma ctx_ex : 1 + 2 = 3.
Proof. find_plus. reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.context',
  },
  ['eval'] = {
    kind = 'tactical',
    syntax = 'eval strategy in term',
    summary = 'In Ltac, reduces a term with a strategy and returns the result as a value.',
    example = [[
Lemma eval_ex : 6 = 6.
Proof.
  let v := eval compute in (2 * 3) in
  change (v = v). reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:tacn.eval',
  },
  ['gfail'] = {
    kind = 'tactical',
    syntax = 'gfail\ngfail n "message"',
    summary = 'Like `fail`, but it runs once for all goals instead of once per goal.',
    example = [[
Lemma gf_ex : True.
Proof. try gfail. exact I. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.gfail',
  },
  ['numgoals'] = {
    kind = 'tactical',
    syntax = 'numgoals',
    summary = 'In Ltac, returns the number of open goals as an integer.',
    example = [[
Lemma ng_ex : True /\ True.
Proof.
  split.
  let n := numgoals in idtac n.
  all: exact I.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.numgoals',
  },
  ['guard'] = {
    kind = 'tactical',
    syntax = 'guard test',
    summary = 'Fails if the integer test is false.',
    details = 'Used with `match` for arithmetic conditions.',
    example = [[
Ltac only_if_single := let n := numgoals in guard n = 1.

Lemma gd_ex : True.
Proof. only_if_single. exact I. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.guard',
  },
  ['has_evar'] = {
    kind = 'tactic',
    syntax = 'has_evar term',
    summary = 'Succeeds if the term contains an existential variable.',
    example = [[
Lemma he_ex : exists n : nat, n = 0.
Proof.
  eexists. match goal with |- ?a = _ => has_evar a end. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ltac.html#coq:tacn.has_evar',
  },
  ['cycle'] = {
    kind = 'tactic',
    syntax = 'cycle n',
    summary = 'Moves the first n goals to the end of the goal list.',
    example = [[
Lemma cycle_ex : forall P Q : Prop, P -> Q -> P /\ Q.
Proof.
  intros P Q hp hq. split.
  cycle 1.
  all: assumption.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:tacn.cycle',
  },
  ['swap'] = {
    kind = 'tactic',
    syntax = 'swap n m',
    summary = 'Exchanges the n-th and m-th goals.',
    example = [[
Lemma swap_ex : forall P Q : Prop, P -> Q -> P /\ Q.
Proof.
  intros P Q hp hq. split.
  swap 1 2.
  all: assumption.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:tacn.swap',
  },
  ['revgoals'] = {
    kind = 'tactic',
    syntax = 'revgoals',
    summary = 'Reverses the order of the open goals.',
    example = [[
Lemma revgoals_ex : forall P Q : Prop, P -> Q -> P /\ Q.
Proof.
  intros P Q hp hq. split.
  revgoals.
  all: assumption.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:tacn.revgoals',
  },
  ['classical_left'] = {
    kind = 'tactic',
    syntax = 'classical_left',
    summary = 'Classical version of `left` for `A \\/ B`: assumes `~B` and asks to prove `A`.',
    details = 'Needs excluded middle.',
    example = [[
From Stdlib Require Import Classical.

Lemma cl_ex : forall P : Prop, P \/ ~ P.
Proof.
  intros P. classical_left. apply NNPP. assumption.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.classical_left',
  },
  ['classical_right'] = {
    kind = 'tactic',
    syntax = 'classical_right',
    summary = 'Classical version of `right` for `A \\/ B`: assumes `~A` and asks to prove `B`.',
    details = 'Needs excluded middle.',
    example = [[
From Stdlib Require Import Classical.

Lemma cr_ex : forall P : Prop, P \/ ~ P.
Proof.
  intros P. classical_right. assumption.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.classical_right',
  },
  ['congr'] = {
    kind = 'tactic',
    syntax = 'congr n term\ncongr term',
    summary = 'SSReflect congruence: reduces `f a = f b` to `a = b`, with control over how deep to go.',
    details = 'Needs `From Stdlib Require Import ssreflect`. A more precise `f_equal`.',
    example = [[
From Stdlib Require Import ssreflect.

Lemma congr_ex : forall a b : nat, a = b -> S a = S b.
Proof.
  move=> a b h. by congr S.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ssreflect-proof-language.html#coq:tacn.congr',
  },
  ['btauto'] = {
    kind = 'tactic',
    syntax = 'btauto',
    summary = 'Decides boolean tautologies with `&&`, `||`, `negb`, `xorb` and `implb`.',
    example = [[
From Stdlib Require Import Bool.
From Stdlib Require Import Btauto.

Lemma bt_ex : forall a b : bool, a && b = b && a.
Proof. intros a b. btauto. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/logic.html#coq:tacn.btauto',
  },
  ['psatz'] = {
    kind = 'tactic',
    syntax = 'psatz domain n',
    summary = 'Proves polynomial arithmetic goals using Positivstellensatz certificates, over `Z`, `Q` or `R`.',
    details = 'Needs `From Stdlib Require Import Psatz` and an external `csdpcert` program for nonlinear problems.',
    example = [[
From Stdlib Require Import ZArith Psatz.
Open Scope Z_scope.

Lemma ps_ex : forall x : Z, x > 0 -> x + 1 > 0.
Proof. intros x h. psatz Z 2. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/micromega.html#coq:tacn.psatz',
  },
  ['zify'] = {
    kind = 'tactic',
    syntax = 'zify',
    summary = 'Converts `nat`, `N` and `positive` facts to `Z` so that `lia` and friends can work on them.',
    example = [[
From Stdlib Require Import ZArith Lia.

Lemma zify_ex : forall a b : nat, a - b <= a.
Proof. intros a b. zify. lia. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/micromega.html#coq:tacn.zify',
  },
  ['ring_simplify'] = {
    kind = 'tactic',
    syntax = 'ring_simplify term ...\nring_simplify in ident',
    summary = 'Normalises the goal as a ring polynomial without closing it.',
    example = [[
From Stdlib Require Import ZArith Ring.
Open Scope Z_scope.

Lemma rs_ex : forall a b : Z, (a + b) * 2 = 2 * a + 2 * b.
Proof. intros a b. ring_simplify. reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/ring.html#coq:tacn.ring_simplify',
  },
  ['field_simplify'] = {
    kind = 'tactic',
    syntax = 'field_simplify term ...\nfield_simplify in ident',
    summary = 'Simplifies fractions in the goal to a single quotient without closing it.',
    example = [[
From Stdlib Require Import Reals Field.
Open Scope R_scope.

Lemma fs_ex : forall x : R, x <> 0 -> x / x + 0 = 1.
Proof. intros x h. field_simplify; auto. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/ring.html#coq:tacn.field_simplify',
  },
  ['nsatz'] = {
    kind = 'tactic',
    syntax = 'nsatz',
    summary = 'Proves equalities that follow from other polynomial equalities, using Groebner bases over integral domains.',
    example = [[
From Stdlib Require Import ZNsatz ZArith.
Open Scope Z_scope.

Lemma ns_ex : forall x y : Z, x = y -> x * x = y * y.
Proof. intros x y h. nsatz. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/nsatz.html#coq:tacn.nsatz',
  },
  ['setoid_reflexivity'] = {
    kind = 'tactic',
    syntax = 'setoid_reflexivity',
    summary = 'Proves goals that are reflexive for a registered relation.',
    example = [[
From Stdlib Require Import Setoid.

Lemma sref_ex : forall P : Prop, P <-> P.
Proof. intros P. setoid_reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/generalized-rewriting.html#coq:tacn.setoid_reflexivity',
  },
  ['setoid_symmetry'] = {
    kind = 'tactic',
    syntax = 'setoid_symmetry',
    summary = 'Swaps the sides of a goal in a symmetric registered relation.',
    example = [[
From Stdlib Require Import Setoid.

Lemma ssym_ex : forall P Q : Prop, (Q <-> P) -> (P <-> Q).
Proof. intros P Q h. setoid_symmetry. exact h. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/generalized-rewriting.html#coq:tacn.setoid_symmetry',
  },
  ['setoid_transitivity'] = {
    kind = 'tactic',
    syntax = 'setoid_transitivity term',
    summary = 'Splits a goal in a transitive registered relation through an intermediate term.',
    example = [[
From Stdlib Require Import Setoid.

Lemma str_ex : forall P Q R : Prop, (P <-> Q) -> (Q <-> R) -> (P <-> R).
Proof. intros P Q R h1 h2. setoid_transitivity Q; assumption. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/generalized-rewriting.html#coq:tacn.setoid_transitivity',
  },
  ['setoid_replace'] = {
    kind = 'tactic',
    syntax = 'setoid_replace term with term\nsetoid_replace term with term using relation ident',
    summary = 'Like `replace`, for a registered equivalence instead of `=`.',
    example = [[
From Stdlib Require Import Setoid.

Lemma srep_ex : forall P Q : Prop, (P <-> Q) -> (P /\ True <-> Q).
Proof.
  intros P Q h. setoid_replace P with Q.
  - tauto.
  - exact h.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/generalized-rewriting.html#coq:tacn.setoid_replace',
  },
  ['info_auto'] = {
    kind = 'tactic',
    syntax = 'info_auto\ninfo_eauto\ninfo_trivial',
    summary = 'Like `auto`, but prints the proof it found as a sequence of basic tactics.',
    example = [[
Lemma ia_ex : forall P Q : Prop, P -> Q -> P /\ Q.
Proof. info_auto. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/auto.html#coq:tacn.info_auto',
  },
  ['debug auto'] = {
    kind = 'tactic',
    syntax = 'debug auto\ndebug eauto\ndebug trivial',
    summary = 'Runs `auto` and prints every hint it tries, with depth.',
    details = 'Use it to see why a hint is not used.',
    example = [[
Lemma da_ex : forall P Q : Prop, P -> Q -> P /\ Q.
Proof. debug auto. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/auto.html#coq:tacn.debug-auto',
  },
  ['eauto with'] = {
    kind = 'tactic',
    syntax = 'eauto with db ...\neauto with *',
    summary = 'Runs `eauto` using the hint databases named after `with`.',
    details = '`*` means all databases.',
    example = [[
From Stdlib Require Import Arith.

Create HintDb ineq.
Hint Resolve Nat.le_trans : ineq.

Lemma ew_ex : forall a b c : nat, a <= b -> b <= c -> a <= c.
Proof. intros. eauto with ineq. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/automatic-tactics/auto.html#coq:tacn.eauto',
  },
  ['with'] = {
    kind = 'term',
    syntax = 'apply lemma with (x := term) (y := term)\nInductive ... with ... \nmatch ... with ... end',
    summary = 'Introduces named or positional arguments to a tactic, mutually recursive definitions, or the arms of a `match`.',
    details = 'In tactics, `with` supplies bindings like `apply le_trans with (m := b)`. In definitions it joins mutually recursive types or functions.',
    example = [[
From Stdlib Require Import Arith.

Lemma with_ex : forall a b c : nat, a <= b -> b <= c -> a <= c.
Proof.
  intros a b c h1 h2.
  apply Nat.le_trans with (m := b); assumption.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.apply',
  },
  ['apply ... in'] = {
    kind = 'tactic',
    syntax = 'apply term in ident\napply term in ident as intro_pattern',
    summary = 'Applies a lemma forward to a hypothesis: if `h : P` and the lemma is `P -> Q`, `h` becomes `Q`.',
    example = [[
Lemma ai_ex : forall P Q : Prop, (P -> Q) -> P -> Q.
Proof.
  intros P Q f h. apply f in h. exact h.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.apply',
  },
  ['intros patterns'] = {
    kind = 'tactic',
    syntax = 'intros [a b] (c & d) [e | f] -> <- ? _ %lemma',
    summary = 'Intro patterns shape what `intros`, `destruct`, `induction` and `inversion ... as` introduce.',
    details = '`[a b]` splits a pair or conjunction; `[a | b]` splits a disjunction. `(a & b & c)` is a nested conjunction. `->` and `<-` rewrite with an equation. `?` is a fresh name, `_` clears the hypothesis, `*` introduces everything.',
    example = [[
Lemma ip_ex : forall P Q R : Prop, P /\ (Q \/ R) -> (P /\ Q) \/ (P /\ R).
Proof.
  intros P Q R (hp & [hq | hr]).
  - left. split; assumption.
  - right. split; assumption.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/tactics.html#coq:tacn.intros',
  },
  ['induction using'] = {
    kind = 'tactic',
    syntax = 'induction ident using induction_principle',
    summary = 'Runs induction with a given principle, such as strong induction or a custom `_ind` scheme.',
    example = [[
From Stdlib Require Import Arith.

Lemma iu_ex : forall n : nat, n * 1 = n.
Proof.
  intros n. induction n using lt_wf_ind.
  destruct n as [| k].
  - reflexivity.
  - simpl. rewrite Nat.mul_1_r. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/reasoning-inductives.html#coq:tacn.induction',
  },
  ['fun'] = {
    kind = 'term',
    syntax = "fun binders => term\nfun (x : type) => term\nfun '(a, b) => term",
    summary = 'An anonymous function.',
    details = "`fun x => t` is the function that returns `t` for `x`. Binders can be grouped, `fun (x y : nat) => ...`. A pattern with a quote, `fun '(a, b) => ...`, destructs a pair.",
    example = [[
Definition add_one : nat -> nat := fun n => n + 1.

Compute (fun (a b : nat) => a * b) 3 4.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/assumptions.html#grammar-token-term_forall_or_fun',
  },
  ['forall'] = {
    kind = 'term',
    syntax = 'forall binders, type',
    summary = 'Universal quantification and dependent function types.',
    details = '`A -> B` is `forall _ : A, B`.',
    example = [[
Definition id_type : Type := forall A : Type, A -> A.

Definition my_id : id_type := fun A x => x.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/assumptions.html#grammar-token-term_forall_or_fun',
  },
  ['if'] = {
    kind = 'term',
    syntax = 'if term then term else term\nif term is pattern then term else term',
    summary = 'Conditional on a value of an inductive type with two constructors, usually `bool`.',
    details = 'The first constructor takes the `then` branch.',
    example = [[
Definition abs_diff (a b : nat) : nat :=
  if Nat.leb a b then b - a else a - b.

Compute abs_diff 3 8.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/extensions/match.html#grammar-token-term_if',
  },
  ['then'] = {
    kind = 'term',
    syntax = 'if term then term else term',
    summary = 'Introduces the branch taken when the condition of an `if` is true.',
    details = 'Also used in Ltac `tryif`.',
    example = [[
Definition sign (n : nat) : nat := if Nat.eqb n 0 then 0 else 1.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/extensions/match.html#grammar-token-term_if',
  },
  ['else'] = {
    kind = 'term',
    syntax = 'if term then term else term',
    summary = 'Introduces the branch taken when the condition of an `if` is false.',
    example = [[
Definition sign (n : nat) : nat := if Nat.eqb n 0 then 0 else 1.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/extensions/match.html#grammar-token-term_if',
  },
  ['return'] = {
    kind = 'term',
    syntax = 'match term as ident in pattern return type with ... end',
    summary = 'Gives the result type of a `match`, which can depend on the matched value or its indices.',
    details = 'Needed for dependent matches where the branches have different types. Often inferred.',
    example = [[
Definition pred_dep (n : nat) : match n with 0 => unit | S _ => nat end :=
  match n return match n with 0 => unit | S _ => nat end with
  | 0 => tt
  | S k => k
  end.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/variants.html#grammar-token-term_match',
  },
  ['as'] = {
    kind = 'term',
    syntax = 'match term as ident return type with ... end\nintros [a b] as ... \ndestruct term as pattern',
    summary = 'Names the matched value in a `match` return clause, or the introduced names in tactics like `destruct ... as`.',
    example = [[
Definition id_nat (n : nat) : nat :=
  match n as m return nat with
  | 0 => 0
  | S k => S k
  end.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/variants.html#grammar-token-term_match',
  },
  ['in'] = {
    kind = 'term',
    syntax = 'let x := term in term\nmatch term in type with ... end\ntactic in ident',
    summary = 'Ends the binding of a `let`, names indices in a `match` return clause, or targets a hypothesis in tactics.',
    example = [[
From Stdlib Require Import Arith.

Definition cube (n : nat) : nat :=
  let sq := n * n in
  sq * n.

Lemma in_ex : forall n : nat, n + 0 = n -> n = n.
Proof. intros n h. rewrite Nat.add_0_r in h. exact h. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/definitions.html#grammar-token-term_let',
  },
  ['end'] = {
    kind = 'term',
    syntax = 'match term with ... end\nEnd ident.',
    summary = 'Closes a `match`.',
    details = 'The command `End` closes a section or module; this is the term keyword in lowercase.',
    example = [[
Definition not_bool (b : bool) : bool :=
  match b with
  | true => false
  | false => true
  end.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/variants.html#grammar-token-term_match',
  },
  ['struct'] = {
    kind = 'term',
    syntax = 'Fixpoint f (x : A) (y : B) {struct x} : C := ...',
    summary = 'Names the argument a `Fixpoint` recurses on.',
    details = 'Normally inferred. Needed when the checker picks the wrong argument. `{measure f}` and `{wf R x}` need `Program` or `Function`.',
    example = [[
From Stdlib Require Import List.
Import ListNotations.

Fixpoint app_nat (l1 l2 : list nat) {struct l1} : list nat :=
  match l1 with
  | nil => l2
  | x :: rest => x :: app_nat rest l2
  end.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/inductive.html#coq:cmd.Fixpoint',
  },
  ['Prop'] = {
    kind = 'term',
    syntax = 'Prop',
    summary = 'The sort of logical propositions.',
    details = 'Proofs are erased on extraction. It is impredicative. Anything of type `Prop` is a proposition, and its inhabitants are proofs. A `Prop` cannot be eliminated into `Type` except for singleton cases.',
    example = [[
Definition always_holds : Prop := forall n : nat, n = n.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/sorts.html#grammar-token-sort',
  },
  ['Type'] = {
    kind = 'term',
    syntax = 'Type\nType@{u}\nType@{u+1}',
    summary = 'The sort of types at some universe level, inferred by Rocq.',
    details = '`Type` is its own universe in the hierarchy. Each `Type` is a fresh level. Use `Set Printing Universes` to see them. Universe errors mean the constraints are inconsistent.',
    example = [[
Definition type_of_nat : Type := nat.
Check Type.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/sorts.html#grammar-token-sort',
  },
  ['SProp'] = {
    kind = 'term',
    syntax = 'SProp',
    summary = 'The sort of strict propositions, whose proofs are definitionally equal.',
    details = 'Proof irrelevance is built in. Needs `-allow-sprop` or `Set Allow StrictProp`. Types in it, like `Squash` or accessibility, make proofs compare equal by conversion.',
    example = [[
Set Allow StrictProp.
Inductive sTrue : SProp := sI.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/sorts.html#grammar-token-sort',
  },
  ['cofix (term)'] = {
    kind = 'term',
    syntax = 'cofix ident binders : type := term\n  with ... for ident',
    summary = 'An anonymous corecursive definition, the term form of `CoFixpoint`.',
    example = [[
CoInductive stream (A : Type) : Type := Cons : A -> stream A -> stream A.

Definition ones : stream nat := cofix ones := Cons nat 1 ones.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/coinductive.html#grammar-token-term_cofix',
  },
  ['#[local]'] = {
    kind = 'attribute',
    syntax = '#[local] command',
    summary = 'Limits a command to the current section or module.',
    details = 'It is not visible when the module is imported elsewhere.',
    example = [[
Module M.
  #[local] Notation "x +++ y" := (x + y) (at level 50).
  Definition f := 1 +++ 2.
End M.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/modules.html#coq:attr.local',
  },
  ['#[global]'] = {
    kind = 'attribute',
    syntax = '#[global] command',
    summary = 'Makes a command, such as a `Hint` or `Instance`, apply globally, beyond the current section or module.',
    example = [[
From Stdlib Require Import Arith.

#[global] Hint Resolve Nat.le_refl : core.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/modules.html#coq:attr.global',
  },
  ['#[export]'] = {
    kind = 'attribute',
    syntax = '#[export] command',
    summary = 'Makes a hint or instance available whenever the enclosing module is `Import`ed, but not by `Require` alone.',
    details = 'This is the recommended default for hints and instances in libraries.',
    example = [[
From Stdlib Require Import Arith.

Module M.
  #[export] Hint Resolve Nat.le_refl : core.
End M.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/modules.html#coq:attr.export',
  },
  ['#[program]'] = {
    kind = 'attribute',
    syntax = '#[program] Definition ...',
    summary = 'Same as writing `Program` before the command.',
    example = [[
From Stdlib Require Import Lia.
From Stdlib Require Import Program.

#[program] Definition succ_pos (n : nat) : { m : nat | m > 0 } := exist _ (S n) _.
Next Obligation. lia. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/program.html#coq:attr.program',
  },
  ['#[universes(polymorphic)]'] = {
    kind = 'attribute',
    syntax = '#[universes(polymorphic)] command\n#[universes(polymorphic, cumulative)] command',
    summary = 'Makes a definition universe polymorphic, so it works at any universe level.',
    details = 'Same as the older `Polymorphic` prefix. Add `cumulative` for inductive types that should be cumulative.',
    example = [[
#[universes(polymorphic)] Definition poly_id (A : Type) (a : A) : A := a.

Check poly_id nat 1.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/universe-polymorphism.html#coq:attr.universes(polymorphic)',
  },
  ['#[deprecated]'] = {
    kind = 'attribute',
    syntax = '#[deprecated(since = "version", note = "message")] command',
    summary = 'Marks a definition as deprecated.',
    details = 'Using it later prints a warning with the given note.',
    example = [[
#[deprecated(since = "1.0", note = "use new_name")]
Definition old_name := 1.

Definition new_name := 1.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/using/libraries/writing.html#coq:attr.deprecated',
  },
  ['#[refine]'] = {
    kind = 'attribute',
    syntax = '#[refine] Instance ident : type := term.',
    summary = 'Lets `Instance` take a term with holes, which become goals to prove in proof mode.',
    example = [[
From Stdlib Require Import Arith.

Class Pos (n : nat) := pos : 0 < n.

#[refine] Instance pos_one : Pos 1 := { pos := _ }.
Proof. apply Nat.lt_0_succ. Defined.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/type-classes.html#coq:attr.refine',
  },
  ['#[canonical]'] = {
    kind = 'attribute',
    syntax = '#[canonical] Definition ...\n#[canonical=no] ...',
    summary = 'Declares the definition or record field as a canonical structure.',
    example = [[
Structure pointed := { carrier : Type; point : carrier }.

#[canonical] Definition pointed_nat : pointed := {| carrier := nat; point := 0 |}.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/extensions/canonical.html#coq:attr.canonical',
  },
  ['#[projections(primitive)]'] = {
    kind = 'attribute',
    syntax = '#[projections(primitive)] Record ...',
    summary = 'Makes a record use primitive projections, which have better eta behaviour and smaller terms.',
    example = [[
#[projections(primitive)] Record pair := mk_pair { first : nat; second : nat }.

Check mk_pair 1 2.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/records.html#coq:attr.projections(primitive)',
  },
  ['#[warnings]'] = {
    kind = 'attribute',
    syntax = '#[warnings("-name,+name")] command',
    summary = 'Enables or disables warnings by name for one command.',
    example = [[
#[warnings="-unused-variable"] Definition k := 1.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/basic.html#coq:attr.warnings',
  },
  ['#[using]'] = {
    kind = 'attribute',
    syntax = '#[using="vars"] Lemma ...',
    summary = 'Declares which section variables a lemma depends on, like `Proof using`.',
    example = [[
Section S.
  Variable n : nat.
  Hypothesis h : n = 0.
  #[using="n h"] Lemma n_zero : n + 0 = 0.
  Proof. rewrite h. reflexivity. Qed.
End S.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:attr.using',
  },
  ['#[clearbody]'] = {
    kind = 'attribute',
    syntax = '#[clearbody] Let ...',
    summary = 'Makes a section `Let` opaque, so its body is forgotten outside of the section definition.',
    example = [[
Section S.
  #[clearbody] Let k : nat := 3.
End S.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/sections.html#coq:attr.clearbody',
  },
  ['#[reversible]'] = {
    kind = 'attribute',
    syntax = '#[reversible] Coercion f : A >-> B.',
    summary = 'Makes a coercion usable in reverse by unification, for example to find the argument from the result.',
    example = [[
Definition to_nat (b : bool) : nat := if b then 1 else 0.
#[reversible] Coercion to_nat : bool >-> nat.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/implicit-coercions.html#coq:attr.reversible',
  },
  ['#[mode]'] = {
    kind = 'attribute',
    syntax = '#[mode="+ -"] Class ...',
    summary = 'Sets the modes of class arguments: `+` input, `-` output.',
    details = 'Instance search only runs when the inputs are known.',
    example = [[
#[mode="+ -"] Class Conv (A B : Type) := conv : A -> B.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/type-classes.html#coq:attr.mode',
  },
  ['#[bypass_check]'] = {
    kind = 'attribute',
    syntax = '#[bypass_check(guard)] Fixpoint ...\n#[bypass_check(positivity)] Inductive ...',
    summary = 'Skips a kernel check on one definition: `guard`, `positivity` or `universes`.',
    details = 'Makes the result unsound. The checked definition is tagged and appears in `Print Assumptions`.',
    example = [[
#[bypass_check(guard)] Fixpoint bad (n : nat) : nat := bad n.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/vernacular-commands.html#coq:attr.bypass_check(guard)',
  },
  ['Local'] = {
    kind = 'attribute',
    syntax = 'Local Definition ... | Local Notation ... | Local Hint ... | Local Instance ...',
    summary = 'Older prefix for `#[local]`: keeps the command inside the current section or module.',
    example = [[
Module M.
  Local Definition hidden := 1.
End M.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/modules.html#coq:attr.local',
  },
  ['Global'] = {
    kind = 'attribute',
    syntax = 'Global Hint ... | Global Instance ... | Global Open Scope ...',
    summary = 'Older prefix for `#[global]`: the command stays active outside the section or module.',
    example = [[
From Stdlib Require Import Arith.

Module M.
  Global Hint Resolve Nat.le_refl : core.
End M.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/modules.html#coq:attr.global',
  },
  ['Polymorphic'] = {
    kind = 'attribute',
    syntax = 'Polymorphic Definition ... | Polymorphic Inductive ...',
    summary = 'Older prefix for `#[universes(polymorphic)]`.',
    example = [[
Polymorphic Definition pid (A : Type) (a : A) := a.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/universe-polymorphism.html#coq:attr.Polymorphic',
  },
  ['apply:'] = {
    kind = 'tactic',
    syntax = 'apply: term ...',
    summary = 'SSReflect `apply`.',
    details = 'It is `exact` for views, and leaves the remaining premises as goals. Uses `:` to move items. Needs `From Stdlib Require Import ssreflect`. `apply: h` unlike `apply h` does not unify up to conversion beyond a single step.',
    example = [[
From Stdlib Require Import ssreflect.

Lemma ssr_apply : forall P Q : Prop, (P -> Q) -> P -> Q.
Proof.
  move=> P Q hpq hp. apply: hpq. exact: hp.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ssreflect-proof-language.html#coq:tacn.apply-(ssreflect)',
  },
  ['exact:'] = {
    kind = 'tactic',
    syntax = 'exact: term ...',
    summary = 'SSReflect `exact`.',
    details = 'Closes the goal with a term, moving the listed items into the goal first.',
    example = [[
From Stdlib Require Import ssreflect.

Lemma ssr_exact : forall P : Prop, P -> P.
Proof. move=> P hp. exact: hp. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ssreflect-proof-language.html#coq:tacn.exact-(ssreflect)',
  },
  ['move:'] = {
    kind = 'tactic',
    syntax = 'move: term ...\nmove=> intro_pattern',
    summary = 'SSReflect `move`.',
    details = 'Before the colon it pushes items into the goal. After `=>` it introduces names. `move=> a b` is like `intros a b`. `move: h` is like `revert h`. They combine: `move: h => h2`.',
    example = [[
From Stdlib Require Import ssreflect.

Lemma ssr_move : forall a b : nat, a = b -> b = a.
Proof. move=> a b h. move: h. move=> h2. by rewrite h2. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ssreflect-proof-language.html#coq:tacn.move-(ssreflect)',
  },
  ['case:'] = {
    kind = 'tactic',
    syntax = 'case: term => intro_pattern',
    summary = 'SSReflect `case`.',
    details = 'Case analysis on a term pushed from the context, naming the new variables after `=>`.',
    example = [[
From Stdlib Require Import ssreflect.

Lemma ssr_case : forall b : bool, b = true \/ b = false.
Proof. move=> b. case: b; [by left | by right]. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ssreflect-proof-language.html#coq:tacn.case-(ssreflect)',
  },
  ['elim:'] = {
    kind = 'tactic',
    syntax = 'elim: term => intro_pattern',
    summary = 'SSReflect `elim`.',
    details = 'Induction on a term from the context, generalising what you push, and naming cases after `=>`.',
    example = [[
From Stdlib Require Import ssreflect.

Lemma ssr_elim : forall n : nat, n + 0 = n.
Proof.
  move=> n. elim: n => [| k IH].
  - by [].
  - by rewrite /= IH.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ssreflect-proof-language.html#coq:tacn.elim-(ssreflect)',
  },
  ['have'] = {
    kind = 'tactic',
    syntax = 'have name : type := term\nhave name : type by tactic\nhave name : type.',
    summary = 'SSReflect forward step: states a fact and proves it, adding it to the context.',
    details = 'The proof of the fact comes first. Needs `ssreflect`. `have: type` with no name adds it as the top of the goal. `have name := term` uses a term directly.',
    example = [[
From Stdlib Require Import Arith.
From Stdlib Require Import ssreflect.

Lemma ssr_have : forall a b : nat, a + b = b + a.
Proof.
  move=> a b.
  have h : b + a = a + b by apply: Nat.add_comm.
  by rewrite h.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ssreflect-proof-language.html#coq:tacn.have',
  },
  ['suff'] = {
    kind = 'tactic',
    syntax = 'suff name : type\nsuffices name : type',
    summary = 'SSReflect `enough`: first prove the goal using a stated fact, then prove the fact.',
    example = [[
From Stdlib Require Import Arith.
From Stdlib Require Import ssreflect.

Lemma ssr_suff : forall n : nat, n * 1 = n.
Proof.
  move=> n.
  suff h : n * 1 = n + 0 by rewrite h Nat.add_0_r.
  by rewrite Nat.mul_1_r Nat.add_0_r.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ssreflect-proof-language.html#coq:tacn.suff',
  },
  ['suffices'] = {
    kind = 'tactic',
    syntax = 'suffices name : type',
    summary = 'Long form of `suff`.',
    example = [[
From Stdlib Require Import ssreflect.

Lemma ssr_suffices : forall P Q : Prop, (P -> Q) -> P -> Q.
Proof.
  move=> P Q f hp.
  suffices hp2 : P by apply: f.
  exact: hp.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ssreflect-proof-language.html#coq:tacn.suffices',
  },
  ['wlog'] = {
    kind = 'tactic',
    syntax = 'wlog name : vars / type',
    summary = 'SSReflect "without loss of generality".',
    details = 'Asserts a stronger hypothesis, then proves the original goal from the general case. Generates two goals: the main goal assuming the extra hypothesis, and the reduction of the general case. The listed variables are generalised in the stronger claim.',
    example = [[
From Stdlib Require Import ssreflect.
From Stdlib Require Import Arith Lia.

Lemma wlog_ex : forall a b : nat, Nat.max a b = Nat.max b a.
Proof.
  move=> a b.
  wlog h : a b / a <= b => [hw |].
  - case: (Nat.le_ge_cases a b) => hab.
    + exact: hw.
    + by symmetry; apply: hw.
  - by lia.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ssreflect-proof-language.html#coq:tacn.wlog',
  },
  ['done'] = {
    kind = 'tactic',
    syntax = 'done',
    summary = 'SSReflect terminal tactic.',
    details = 'Closes the goal with trivial steps, and fails if it cannot.',
    example = [[
From Stdlib Require Import ssreflect.

Lemma ssr_done : forall n : nat, n = n.
Proof. move=> n. done. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ssreflect-proof-language.html#coq:tacn.done',
  },
  ['by'] = {
    kind = 'tactic',
    syntax = 'by tactic\nby [tactic | tactic]',
    summary = 'SSReflect terminal tactic: run the tactic and then `done`.',
    details = 'The goal must be closed.',
    example = [[
From Stdlib Require Import Arith.
From Stdlib Require Import ssreflect.

Lemma ssr_by : forall n : nat, n + 0 = n.
Proof. move=> n. by rewrite Nat.add_0_r. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ssreflect-proof-language.html#coq:tacn.by',
  },
  ['=>'] = {
    kind = 'tactic',
    syntax = 'tactic => intro_pattern',
    summary = 'SSReflect post-tactic: run the tactic, then introduce names according to the pattern.',
    example = [[
From Stdlib Require Import ssreflect.

Lemma ssr_arrow : forall P Q : Prop, P /\ Q -> Q.
Proof. move=> P Q [hp hq]. exact: hq. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proof-engine/ssreflect-proof-language.html#coq:tacn.=>',
  },
  ['Function'] = {
    kind = 'command',
    syntax = 'Function ident binders {measure f x} : type := term.',
    summary = 'Like `Fixpoint` but supports `measure` and `wf` recursion, and generates a functional induction principle.',
    details = 'Needs `From Stdlib Require Import FunInd Recdef.`. Generates obligations for termination unless you give a proof.',
    example = [[
From Stdlib Require Import Arith Lia.
From Stdlib Require Import FunInd Recdef Arith.

Function gcd' (a b : nat) {measure id a} : nat :=
  match a with
  | 0 => b
  | S _ => gcd' (b mod a) a
  end.
Proof.
  intros a b a' h. unfold id.
  apply Nat.mod_upper_bound. lia.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/using/libraries/funind.html#coq:cmd.Function',
  },
  ['Include'] = {
    kind = 'command',
    syntax = 'Include qualid.\nInclude Type qualid.',
    summary = 'Copies the content of a module into the current one, so you can extend it.',
    example = [[
Module Base.
  Definition a := 1.
End Base.

Module Ext.
  Include Base.
  Definition b := a + 1.
End Ext.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/modules.html#coq:cmd.Include',
  },
  ['Universe'] = {
    kind = 'command',
    syntax = 'Universe ident ...\nConstraint u < v.',
    summary = 'Declares universe level names, which can then be used in `Type@{u}` and constraints.',
    example = [[
Universe u.
Definition type_u : Type@{u + 1} := Type@{u}.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/universe-polymorphism.html#coq:cmd.Universe',
  },
  ['Declare Instance'] = {
    kind = 'command',
    syntax = 'Declare Instance ident : type.',
    summary = 'Declares an instance as an assumption without a body, for use inside a module type or a section.',
    example = [[
Class Default (A : Type) := default : A.

Module Type HAS_DEFAULT.
  Declare Instance d : Default nat.
End HAS_DEFAULT.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/type-classes.html#coq:cmd.Declare-Instance',
  },
  ['Generalizable'] = {
    kind = 'command',
    syntax = 'Generalizable Variables ident ...\nGeneralizable All Variables.',
    summary = 'Allows auto-bound names after a backtick, as in `` `{Eq A} ``, to be generalised as arguments.',
    example = [[
Class Eq (A : Type) := eqb : A -> A -> bool.

Generalizable Variables A.

Definition same `{Eq A} (x y : A) : bool := eqb x y.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/extensions/implicit-arguments.html#coq:cmd.Generalizable',
  },
  ['Add Parametric Relation'] = {
    kind = 'command',
    syntax = 'Add Parametric Relation binders : type R reflexivity proved by term symmetry proved by term transitivity proved by term as ident.',
    summary = 'Registers a relation as a setoid so `rewrite` and `setoid_rewrite` can work with it.',
    example = [[
From Stdlib Require Import Setoid.

Definition same_parity (a b : nat) := Nat.even a = Nat.even b.

Add Parametric Relation : nat same_parity
  reflexivity proved by (fun a => eq_refl)
  symmetry proved by (fun a b h => eq_sym h)
  transitivity proved by (fun a b c h1 h2 => eq_trans h1 h2)
  as parity_rel.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/generalized-rewriting.html#coq:cmd.Add-Parametric-Relation',
  },
  ['Add Morphism'] = {
    kind = 'command',
    syntax = 'Add Morphism ident : ident.\n  ...proof...\nQed.',
    summary = 'Registers that a function respects a relation, so `rewrite` can replace equivalent arguments under it.',
    example = [[
From Stdlib Require Import Setoid Morphisms.

Instance succ_proper : Proper (eq ==> eq) S.
Proof. intros x y h. rewrite h. reflexivity. Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/generalized-rewriting.html#coq:cmd.Add-Morphism',
  },
  ['Extraction'] = {
    kind = 'command',
    syntax = 'Extraction qualid.\nExtraction "file" qualid ... .\nRecursive Extraction qualid.\nSeparate Extraction qualid.',
    summary = 'Prints the OCaml, Haskell or Scheme code that corresponds to a definition, with proofs erased.',
    example = [[
From Stdlib Require Import Extraction.

Definition double (n : nat) : nat := n + n.

Extraction double.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/extraction.html#coq:cmd.Extraction',
  },
  ['Derive'] = {
    kind = 'command',
    syntax = 'Derive ident in type as ident.',
    summary = 'Introduces a term and a proof together: you prove a property, and the term is found by the proof.',
    example = [[
From Stdlib Require Import Derive.

Derive pick in (pick = 3 + 4) as pick_eq.
Proof.
  subst pick. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/miscellaneous-extensions.html#coq:cmd.Derive',
  },
  ['Proof using'] = {
    kind = 'command',
    syntax = 'Proof using ident ... .\nProof using All.\nProof using Type.',
    summary = 'Declares which section variables a theorem depends on, instead of letting Rocq guess from its proof script.',
    example = [[
Section S.
  Variable n : nat.
  Hypothesis h : n = 0.
  Lemma use_h : n + 1 = 1.
  Proof using n h. rewrite h. reflexivity. Qed.
End S.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:cmd.Proof-using',
  },
  ['Restart'] = {
    kind = 'command',
    syntax = 'Restart.',
    summary = 'Throws away the current proof script and starts again from the initial goal.',
    example = [[
Lemma re : 1 = 1.
Proof.
  intros. Restart. reflexivity.
Qed.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/proof-mode.html#coq:cmd.Restart',
  },
  ['Declare Module'] = {
    kind = 'command',
    syntax = 'Declare Module ident : Sig.',
    summary = 'Declares an abstract module with a given signature, as an assumption.',
    example = [[
Module Type S.
  Parameter t : Type.
End S.

Declare Module M : S.
Check M.t.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/language/core/modules.html#coq:cmd.Declare-Module',
  },
  ['Typeclasses Opaque'] = {
    kind = 'command',
    syntax = 'Typeclasses Opaque qualid ... .\nTypeclasses Transparent qualid ... .',
    summary = 'Stops instance search from unfolding the given constants.',
    details = '`Transparent` allows it again.',
    example = [[
Definition my_nat := nat.
Typeclasses Opaque my_nat.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/addendum/type-classes.html#coq:cmd.Typeclasses-Opaque',
  },
  ['Strategy'] = {
    kind = 'command',
    syntax = 'Strategy level [qualid ...].',
    summary = 'Sets the unfolding priority of constants for conversion.',
    details = 'Higher levels unfold later, `opaque` never.',
    example = [[
Definition slow (n : nat) := n + n.
Strategy 10 [slow].]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/proofs/writing-proofs/equality.html#coq:cmd.Strategy',
  },
  ['Declare Custom Entry'] = {
    kind = 'command',
    syntax = 'Declare Custom Entry ident.',
    summary = 'Creates a new grammar entry, so you can embed a small language with its own notations.',
    example = [[
Declare Custom Entry expr.
Notation "<{ e }>" := e (e custom expr at level 99).]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/user-extensions/syntax-extensions.html#coq:cmd.Declare-Custom-Entry',
  },
  ['Number Notation'] = {
    kind = 'command',
    syntax = 'Number Notation type parser printer : scope.',
    summary = 'Lets numerals like `42` stand for values of a custom type, using parsing and printing functions.',
    example = [[
Inductive my_nat := MZ | MS (n : my_nat).

Fixpoint of_nat_my (n : nat) : my_nat :=
  match n with 0 => MZ | S k => MS (of_nat_my k) end.
Fixpoint to_nat_my (m : my_nat) : nat :=
  match m with MZ => 0 | MS k => S (to_nat_my k) end.

Definition of_uint (u : Number.uint) : my_nat := of_nat_my (Nat.of_num_uint u).
Definition to_uint (m : my_nat) : Number.uint := Nat.to_num_uint (to_nat_my m).

Declare Scope my_scope.
Delimit Scope my_scope with my.
Number Notation my_nat of_uint to_uint : my_scope.

Check 3%my.]],
    url = 'https://rocq-prover.org/doc/V9.1.0/refman/user-extensions/syntax-extensions.html#coq:cmd.Number-Notation',
  },
}
