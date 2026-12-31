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
open Ir

let rec ir_to_c = function
  | Nop -> ";"
  | Assign (sym, e) -> Printf.sprintf "%s = %s;" sym (exp_to_c e)
  | If (cond, then_case, else_case) ->
      Printf.sprintf "if (%s) %s else %s" (exp_to_c cond) (ir_to_c then_case)
        (ir_to_c else_case)
  | While (cond, body) ->
      Printf.sprintf "while (%s) %s" (exp_to_c cond) (ir_to_c body)
  | VarDecl (t, sym, e) ->
      Printf.sprintf "%s %s = %s;" (type_to_c t) sym (exp_to_c e)
  | Return e -> Printf.sprintf "return %s;" (exp_to_c e)
  | Block body -> Printf.sprintf "{%s}" (ir_list_to_c body)
  | FunDecl (fn_name, params, rt, body) -> (
      match body with
      | None ->
          Printf.sprintf "%s %s(%s);" (type_to_c rt) fn_name
            (params_to_c params)
      | Some body ->
          Printf.sprintf "%s %s(%s) {%s}" (type_to_c rt) fn_name
            (params_to_c params) (ir_list_to_c body))
  | Call (callee, params) ->
      Printf.sprintf "%s(%s);" callee (string_of_params exp_to_c params)

and exp_to_c = function
  | IntValue n -> string_of_int n
  | BoolValue b -> string_of_bool b
  | UnitValue u -> "__UNIT_VAL"
  | Var sym -> sym
  | BinOp (op, e1, e2) ->
      Printf.sprintf "%s %s %s" (exp_to_c e1) (binop_to_c op) (exp_to_c e2)
  | Call (callee, params) ->
      Printf.sprintf "%s(%s)" callee (string_of_params exp_to_c params)

and binop_to_c = function
  | Add -> "+"
  | Sub -> "-"
  | Mul -> "*"
  | Gt -> ">"
  | Lt -> "<"

and type_to_c = function TInt -> "int" | TBool -> "bool" | TUnit -> "__unit"

and ir_list_to_c lst =
  let c_code = List.map ir_to_c lst in
  String.concat "\n" c_code

and string_of_params f lst =
  let elements = List.map f lst in
  String.concat ", " elements

and params_to_c lst =
  let params = List.map param_to_c lst in
  String.concat ", " params

and param_to_c = function sym, ty -> Printf.sprintf "%s %s" (type_to_c ty) sym
