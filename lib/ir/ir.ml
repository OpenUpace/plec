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

type binop = Add | Sub | Mul | Gt | Lt
type typ = TInt | TBool | TUnit

type exp_instr =
  | IntValue of int
  | BoolValue of bool
  | UnitValue of unit
  | Var of string
  | BinOp of binop * exp_instr * exp_instr
  | Call of string * exp_instr list

type instr =
  | Nop
  | Assign of string * exp_instr
  | If of exp_instr * instr * instr
  | While of exp_instr * instr
  | VarDecl of typ * string * exp_instr
  | Block of instr list
  | Return of exp_instr
  | FunDecl of string * (string * typ) list * typ * instr list option
  | Call of string * exp_instr list

let rec lowing_of_expr = function
  | Lit (l, loc) -> (
      match l with
      | IntLit n -> IntValue n
      | BoolLit b -> BoolValue b
      | UnitLit u -> UnitValue u)
  | Var (sym, loc) -> Var sym
  | BinOp (op, e1, e2, loc) ->
      BinOp (op_to_op op, lowing_of_expr e1, lowing_of_expr e2)
  | Call (callee, params, loc) -> Call (callee, List.map lowing_of_expr params)

and op_to_op = function
  | Add -> Add
  | Sub -> Sub
  | Mul -> Mul
  | Gt -> Gt
  | Lt -> Lt

let rec lowing_of_stmt = function
  | Pass -> Nop
  | Assign (sym, e, loc) -> Assign (sym, lowing_of_expr e)
  | If (e, s1, s2, loc) ->
      If (lowing_of_expr e, lowing_of_stmt s1, lowing_of_stmt s2)
  | While (e, s, loc) -> While (lowing_of_expr e, lowing_of_stmt s)
  | VarDecl (t, sym, e, loc) -> VarDecl (type_to_type t, sym, lowing_of_expr e)
  | Block stmt_list -> Block (List.map lowing_of_stmt stmt_list)
  | Return (e, loc) -> Return (lowing_of_expr e)
  | FunDecl (fn_name, params, rt, stmt_list) -> (
      match stmt_list with
      | None ->
          FunDecl (fn_name, List.map pair_to_pair params, type_to_type rt, None)
      | Some stmt_list ->
          FunDecl
            ( fn_name,
              List.map pair_to_pair params,
              type_to_type rt,
              Some (List.map lowing_of_stmt stmt_list) ))
  | Call (callee, params, loc) -> Call (callee, List.map lowing_of_expr params)

(* TODO: Support more types. *)
and type_to_type = function
  | TInt -> TInt
  | TBool -> TBool
  | TUnit -> TUnit
  | _ -> failwith "IR cannot support other types."

and pair_to_pair = function param, typ -> (param, type_to_type typ)
