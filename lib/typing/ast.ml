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

type id = string
type literal = IntLit of int | BoolLit of bool | UnitLit of unit
type binop = Add | Sub | Mul | Gt | Lt
type typ = TInt | TBool | TUnit | TArrow of typ * typ | TUnknown

let rec equal t1 t2 =
  match (t1, t2) with
  | TInt, TInt -> true
  | TBool, TBool -> true
  | TUnit, TUnit -> true
  | TArrow (tl1, tr1), TArrow (tl2, tr2) -> equal tl1 tl2 = equal tr1 tr2
  | _ -> false

type expr =
  | Lit of literal
  | Var of id
  | BinOp of binop * expr * expr
  | Call of id * expr list

type stmt =
  | Pass
  | Assign of expr * expr (* x = e *)
  | If of expr * stmt * stmt
  | While of expr * stmt
  | VarDecl of typ * id * expr (* let var: ty = e *)
  | Block of stmt list
  | Return of expr
  | FunDecl of
      id
      * (id * typ) list
      * typ
      * stmt list option (* fn function_name(a: typ, ...) : typ [stmt] option *)

type prog = stmt list

(* Printer *)
let string_of_literal = function
  | IntLit n -> string_of_int n
  | BoolLit b -> string_of_bool b
  | UnitLit u -> "()"

let rec string_of_type = function
  | TInt -> "int"
  | TBool -> "bool"
  | TUnit -> "unit"
  | TArrow (t1, t2) -> string_of_type t1 ^ " -> " ^ string_of_type t2
  | TUnknown -> "?"

let string_of_binop = function
  | Add -> "+"
  | Sub -> "-"
  | Mul -> "*"
  | Gt -> ">"
  | Lt -> "<"

let rec string_of_expr = function
  | Lit lit -> string_of_literal lit
  | Var id -> id
  | BinOp (op, e1, e2) ->
      string_of_expr e1 ^ " " ^ string_of_binop op ^ " " ^ string_of_expr e2
  | Call (e, lst) -> e ^ string_of_expr_list lst

and string_of_expr_list lst =
  let elements = List.map string_of_expr lst in
  "[" ^ String.concat "; " elements ^ "]"

let rec string_of_stmt = function
  | Pass -> " pass "
  | Assign (x, e) -> string_of_expr x ^ " = " ^ string_of_expr e
  | If (e, s1, s2) ->
      " if " ^ string_of_expr e ^ " then " ^ string_of_stmt s1 ^ " else "
      ^ string_of_stmt s2
  | While (e, s) -> " while " ^ string_of_expr e ^ " do " ^ string_of_stmt s
  | VarDecl (t, v, e) ->
      " let " ^ v ^ " : " ^ string_of_type t ^ " = " ^ string_of_expr e
  | Block ls -> " begin " ^ string_of_stmt_list ls ^ " end "
  | Return e -> " return " ^ string_of_expr e
  | FunDecl (x, lst, ft, s) ->
      " fn " ^ x ^ " (" ^ string_of_tuple_list lst ^ ") : " ^ string_of_type ft
      ^ string_of_list_option s string_of_stmt_list

and string_of_tuple (tuple : id * typ) =
  match tuple with x, t -> x ^ " : " ^ string_of_type t

and string_of_tuple_list (tuple_lst : (id * typ) list) =
  match tuple_lst with
  | [] -> " "
  | hd :: tl -> string_of_tuple hd ^ string_of_tuple_list tl

and string_of_stmt_list lst =
  let elements = List.map string_of_stmt lst in
  "[" ^ String.concat "; " elements ^ "]"

and string_of_list_option (list : 'a list option) (f : 'a list -> string) =
  match list with None -> " none " | Some lst -> f lst
