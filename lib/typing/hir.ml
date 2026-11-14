(*
   Copyright 2026 Ai-Upace

   Licensed under the Apache License, Version 2.0 (the "License");
   you may not use this file except in compliance with the License.
   You may obtain a copy of the License at

       http://www.apache.org/licenses/LICENSE-2.0

   Unless required by applicable law or agreed to in writing, software
   distributed under the License is distributed on an "AS IS" BASIS,
   WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
   See the License for the specific language governing permissions and
   limitations under the License.
*)

open Ast

(*
 * TODO: Implement HIR when the frontend is stable.
 *)

type hir =
  | Alloc of string * typ
  | Store of string * hir_expr
  | Load of string
  | Label of string
  | Branch of typ * string * string * string
    (* br <cond_type> <condition>, label <if_true>, label <if_false> *)
  | Nop

and hir_expr =
  | HIntLit of int
  | HBoolLit of bool
  | HUnitLit of unit
  | HVar of string
  | HBinOp of binop * hir_expr * hir_expr

let rec string_of_hir = function
  | Alloc (x, t) -> " %" ^ x ^ " = %alloc " ^ string_of_type t
  | Store (x, e) -> " %" ^ x ^ " = " ^ "a"
  | Load x -> " load %" ^ x
  | Label s -> s ^ ": "
  | Nop -> " nop "
  | _ -> "TODO"

let rec type_check (s : stmt) acc =
  match s with
  | Pass ->
      let acc = Nop :: acc in
      acc
  | If (e, s1, s2) ->
      let acc = Label "entry" :: acc in
      let acc = Alloc ("ifcond", TBool) :: acc in
      let acc = Store ("ifcond", hir_expr_of_expr e) :: acc in
      let acc = Branch (TBool, "ifcond", "then", "else") :: acc in
      let acc = Label "then" :: acc in
      let acc = type_check s1 acc @ acc in
      let acc = Branch (TBool, "true", "ifcond", "ifcond") :: acc in
      let acc = Label "else" :: acc in
      let acc = type_check s2 acc @ acc in
      let acc = Branch (TBool, "true", "ifcond", "ifcond") :: acc in
      let acc = Label "ifcond" :: acc in
      (* Hack. *)
      acc
  | VarDecl (t, x, e) ->
      let acc = Alloc (x, t) :: acc in
      let acc = Store (x, hir_expr_of_expr e) :: acc in
      acc
  | _ -> failwith "Unsupported!"

and hir_of_expr = function
  | Var x -> Load x
  | Assign (x, e) -> Store (x, hir_expr_of_expr e)
  | _ -> failwith "Other expressions cannot emit the HIR!"

and hir_expr_of_expr = function
  | Lit x -> hir_of_lit x
  | BinOp (op, e1, e2) -> HBinOp (op, hir_expr_of_expr e1, hir_expr_of_expr e2)
  | _ -> failwith "Other expressions cannot emit the HIR Expressions!"

and hir_of_lit = function
  | IntLit i -> HIntLit i
  | BoolLit b -> HBoolLit b
  | UnitLit u -> HUnitLit u
