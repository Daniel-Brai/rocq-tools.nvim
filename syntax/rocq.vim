" Vim syntax file
" Language: Rocq

if exists('b:current_syntax')
  finish
endif

syn case match
" Parse from the top. With minlines a jump deep into a file could start inside a long comment,
" pair its quotes the wrong way and turn everything below into one string.
syn sync fromstart

" Comments nest. Strings inside them may hold *)
" matchgroup keeps a nested comment from starting on the opening (* itself.
syn region rocqComment matchgroup=rocqComment start='(\*' end='\*)' contains=rocqComment,rocqCommentString,rocqTodo,@Spell
syn region rocqDocComment matchgroup=rocqDocComment start='(\*\*\%([^)]\)\@=' end='\*)' contains=rocqComment,rocqCommentString,rocqDocCode,rocqTodo,@Spell
syn region rocqCommentString start='"' end='"' contained
syn region rocqDocCode matchgroup=rocqDocDelim start='\[' end='\]\|\ze\*)' contained contains=rocqDocCode,rocqComment
syn keyword rocqTodo contained TODO FIXME XXX NOTE

syn region rocqString start='"' skip='""' end='"'

" Sentences that start or end a proof
syn keyword rocqProofStart Proof
syn keyword rocqProofEnd Qed Defined Save Abort
syn keyword rocqAdmitted Admitted admit give_up

syn keyword rocqDecl Theorem Lemma Fact Remark Corollary Proposition Property Example Goal nextgroup=rocqDeclName skipwhite
syn keyword rocqDecl Definition Fixpoint CoFixpoint Inductive CoInductive Variant Record Structure Class Instance nextgroup=rocqDeclName skipwhite
syn keyword rocqDecl Let Function Program Equations Canonical Coercion Existing nextgroup=rocqDeclName skipwhite
syn keyword rocqDecl Variable Variables Hypothesis Hypotheses Context Axiom Axioms Parameter Parameters Conjecture nextgroup=rocqDeclName skipwhite
syn keyword rocqDecl Notation Infix Reserved Ltac Ltac2 Tactic Abbreviation nextgroup=rocqDeclName skipwhite

" The name a declaration introduces
syn match rocqDeclName '[A-Za-z_][A-Za-z0-9_\']*' contained

syn keyword rocqVernac Require Import Export From Module Section End Include Open Close Scope Delimit Bind
syn keyword rocqVernac Unset Local Global Polymorphic Monomorphic Arguments Implicit Types
syn keyword rocqVernac Hint Resolve Rewrite Unfold Constructors Extern Opaque Transparent Strategy
syn keyword rocqVernac Check Print Search SearchPattern SearchRewrite About Locate Compute Eval Show Test
syn keyword rocqVernac Declare Create HintDb Generalizable All Universe Universes Constraint Scheme Derive Admit Obligation Obligations Next Solve

syn keyword rocqGallina forall exists fun match with end as in return let if then else fix cofix struct is at level
syn keyword rocqSort Prop Set SProp Type
syn keyword rocqConstant true false O S nil cons tt I None Some

syn keyword rocqTactic intro intros revert generalize clear clearbody rename move subst
syn keyword rocqTactic apply eapply exact eexact refine erefine simple assumption eassumption
syn keyword rocqTactic split esplit left right exists eexists constructor econstructor
syn keyword rocqTactic reflexivity symmetry transitivity etransitivity
syn keyword rocqTactic simpl cbn cbv lazy hnf red unfold fold compute vm_compute native_compute pattern change
syn keyword rocqTactic rewrite erewrite replace setoid_rewrite autorewrite
syn keyword rocqTactic destruct edestruct induction einduction case elim inversion inversion_clear dependent
syn keyword rocqTactic injection discriminate congruence f_equal contradiction exfalso absurd contradict
syn keyword rocqTactic assert enough cut pose set remember specialize epose eset
syn keyword rocqTactic auto eauto trivial easy now tauto intuition firstorder decide lia nia lra nra ring field omega
syn keyword rocqTactic try repeat do first solve progress idtac fail timeout once exactly_once by
syn keyword rocqTactic unshelve shelve focus cycle swap revgoals all
syn keyword rocqTactic typeclasses_eauto exists_inner instantiate evar unify

syn match rocqBullet '^\s*\%([-+*]\+\|[{}]\)'
syn match rocqTerminator '\.\%(\s\|$\)\@='
syn match rocqNumber '\<\d\+\>'
syn match rocqOperator '[=<>]\+\|->\|<-\|<->\|/\\\|\\/\|\~\|:=\|=>\|::\|++\|||\|&&'

hi def link rocqComment Comment
hi def link rocqDocComment Comment
hi def link rocqCommentString String
hi def link rocqDocCode Comment
hi def link rocqDocDelim Comment
hi def link rocqTodo Todo
hi def link rocqString String
hi def link rocqProofStart Keyword
hi def link rocqProofEnd Keyword
hi def link rocqAdmitted WarningMsg
hi def link rocqDecl Keyword
hi def link rocqDeclName Function
hi def link rocqVernac PreProc
hi def link rocqGallina Conditional
hi def link rocqSort Type
hi def link rocqConstant Constant
hi def link rocqTactic Function
hi def link rocqBullet Delimiter
hi def link rocqTerminator Delimiter
hi def link rocqNumber Number
hi def link rocqOperator Operator

let b:current_syntax = 'rocq'
