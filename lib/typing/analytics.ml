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

type symbol_info = { sym_type : typ; is_mutable : bool }
type scope = (string, symbol_info) Hashtbl.t
type symbol_tbl = { mutable scopes : scope list }
type ctx = { mutable ret_typ : typ option }

let create () = { scopes = [ Hashtbl.create 0 ] }
let rec last = function [] -> TUnknown | [ x ] -> x | _ :: xs -> last xs

let enter_scope (symtbl : symbol_tbl) =
  symtbl.scopes <- Hashtbl.create 0 :: symtbl.scopes

let exit_scope (symtbl : symbol_tbl) =
  match symtbl.scopes with
  | [] -> failwith "The stack is empty."
  | [ _ ] -> failwith "Cannot exit the global scope."
  | _ :: xs -> symtbl.scopes <- xs

let lookup symtbl sym loc =
  let rec search = function
    | [] ->
        let error_info =
          string_of_location loc ^ "Unbound symbol '" ^ sym ^ "'."
        in
        failwith error_info
    | x :: xs -> (
        match Hashtbl.find_opt x sym with
        | Some info -> info
        | None -> search xs)
  in
  search symtbl.scopes

let rec extend symtbl (sym : string) (info : symbol_info) =
  match symtbl.scopes with
  | [] -> failwith "The scope stack is empty."
  | x :: xs ->
      if Hashtbl.mem x sym then
        let error_info = "Redefinition of '" ^ sym ^ "'." in
        failwith error_info
      else (
        Hashtbl.replace x sym info;
        symtbl.scopes <- x :: xs)

(* Check whether sym is defined in current scope. *)
let is_defined symtbl sym : bool =
  match symtbl.scopes with [] -> false | x :: _ -> Hashtbl.mem x sym

let typ_mismatch t1 t2 loc =
  let error_info =
    string_of_location loc ^ "This expression has type " ^ string_of_type t1
    ^ " but an expression was expected of type " ^ string_of_type t2
  in
  failwith error_info

(* NOTE: In fact, this function returns symbol_info *)
let rec typeof symtbl = function
  | Lit (l, loc) -> typeof_lit symtbl l
  | Var (sym, loc) -> lookup symtbl sym loc
  | BinOp (op, e1, e2, loc) -> typeof_binop symtbl op e1 e2 loc
  | Call (callee, params, loc) -> typeof_call symtbl callee params loc

and typeof_lit symtbl lit =
  match lit with
  | IntLit _ -> { sym_type = TInt; is_mutable = false }
  | BoolLit _ -> { sym_type = TBool; is_mutable = false }
  | UnitLit _ -> { sym_type = TUnit; is_mutable = false }

(*
 * HACK: Because we have not implemented the type inference; thus, the type of result is empty in error information.
 *)
and typeof_binop symtbl op e1 e2 loc =
  match op with
  | Add | Sub | Mul ->
      let e1_info, e2_info = (typeof symtbl e1, typeof symtbl e2) in
      if e1_info.sym_type = e2_info.sym_type then
        { sym_type = e1_info.sym_type; is_mutable = false }
      else
        typ_mismatch
          (TArrow (e1_info.sym_type, TArrow (e2_info.sym_type, TUnknown)))
          TInt loc
  | Gt | Lt ->
      let e1_info, e2_info = (typeof symtbl e1, typeof symtbl e2) in
      if e1_info.sym_type = e2_info.sym_type then
        { sym_type = TBool; is_mutable = false }
      else
        typ_mismatch
          (TArrow (e1_info.sym_type, TArrow (e2_info.sym_type, TUnknown)))
          (TArrow (TUnknown, TArrow (TUnknown, TBool)))
          loc

and typeof_call symtbl callee params loc =
  let length = List.length params in
  let fn_info = lookup symtbl callee loc in
  let fn_params = type_length fn_info.sym_type in
  let fn_rt = get_last fn_info.sym_type in
  let params_info = List.map (fun e -> typeof symtbl e) params in
  let params_type = List.map get_type params_info in
  let params_type' =
    List.fold_right (fun t acc -> TArrow (t, acc)) params_type fn_rt
  in
  if length <> fn_params then
    failwith
      ("This expression has " ^ string_of_int length
     ^ " arguments but the function '" ^ callee ^ "' was expected of "
     ^ string_of_int fn_params ^ " arguments.")
  else if equal fn_info.sym_type params_type' then
    { sym_type = fn_rt; is_mutable = false }
  else typ_mismatch params_type' fn_info.sym_type loc

and type_length t =
  let rec length acc t =
    match t with TArrow (t1, t2) -> length (acc + 1) t2 | _ -> acc
  in
  length 0 t

and get_type record = match record with { sym_type = t; is_mutable = b } -> t

and get_last typ =
  match typ with
  | TInt -> TInt
  | TBool -> TBool
  | TUnit -> TUnit
  | TUnknown -> TUnknown
  | TArrow (t1, t2) -> get_last t2

let rec check_stmt symtbl ctx s =
  match s with
  | Pass -> ()
  | Assign (sym, e, loc) ->
      let sym_info, e_info = (lookup symtbl sym loc, typeof symtbl e) in
      if sym_info.is_mutable = true then
        if sym_info.sym_type = e_info.sym_type then ()
        else typ_mismatch sym_info.sym_type e_info.sym_type loc
      else
        failwith
          (string_of_location loc ^ "Variable '" ^ sym ^ "' is immutable.")
  | If (e, s1, s2, loc) ->
      let e_info = typeof symtbl e in
      if e_info.sym_type != TBool then typ_mismatch e_info.sym_type TBool loc
      else begin
        check_stmt symtbl ctx s1;
        check_stmt symtbl ctx s2
      end
  | While (e, s, loc) ->
      let e_info = typeof symtbl e in
      if e_info.sym_type != TBool then typ_mismatch e_info.sym_type TBool loc
      else begin
        check_stmt symtbl ctx s
      end
  | VarDecl (t, sym, e, loc) ->
      let e_info = typeof symtbl e in
      if e_info.sym_type <> t then typ_mismatch e_info.sym_type t loc
      else extend symtbl sym { sym_type = t; is_mutable = true }
  | Block stmt_list ->
      (* A statement block creates a new scope; 
         thus, that enables varible shadowing *)
      enter_scope symtbl;
      List.iter (fun s -> check_stmt symtbl ctx s) stmt_list;
      exit_scope symtbl
  | Return (e, loc) -> (
      match ctx.ret_typ with
      | None ->
          failwith
            (string_of_location loc
           ^ "This expression is not in the function body.")
      | Some rt ->
          let e_info = typeof symtbl e in
          if rt = e_info.sym_type then ctx.ret_typ <- Some e_info.sym_type
          else typ_mismatch e_info.sym_type rt loc)
  | FunDecl (fn_name, params, rt, stmt_list) -> (
      let params_type = List.map snd params in
      let params_type =
        List.fold_right (fun t acc -> TArrow (t, acc)) params_type rt
      in
      extend symtbl fn_name { sym_type = params_type; is_mutable = false };
      enter_scope symtbl;
      ctx.ret_typ <- Some rt;
      List.iter
        (fun (param, param_type) ->
          extend symtbl param { sym_type = param_type; is_mutable = true })
        params;
      match stmt_list with
      | None -> exit_scope symtbl
      | Some stmt_list ->
          List.iter (fun x -> check_stmt symtbl ctx x) stmt_list;
          exit_scope symtbl)
  | Call (callee, params, loc) ->
      let length = List.length params in
      let fn_info = lookup symtbl callee loc in
      let fn_params = type_length fn_info.sym_type in
      let fn_rt = get_last fn_info.sym_type in
      let params_info = List.map (fun e -> typeof symtbl e) params in
      let params_type = List.map get_type params_info in
      let params_type' =
        List.fold_right (fun t acc -> TArrow (t, acc)) params_type fn_rt
      in
      if length <> fn_params then
        failwith
          ("This statement has " ^ string_of_int length
         ^ " arguments but the function '" ^ callee ^ "' was expected of "
         ^ string_of_int fn_params ^ " arguments.")
      else if equal fn_info.sym_type params_type' then ()
      else typ_mismatch params_type' fn_info.sym_type loc
