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
  | [] -> failwith "The scope stack is empty."
  | [ _ ] -> failwith "Cannot exit the global scope."
  | _ :: rest -> symtbl.scopes <- rest

let lookup symtbl (x : id) =
  let rec search = function
    | [] -> { sym_type = TUnknown; is_mutable = false }
    | top :: rest -> (
        match Hashtbl.find_opt top x with
        | Some info -> info
        | None ->
            let error_info = "Unbound variable '" ^ x ^ "'" in
            failwith error_info)
  in
  search symtbl.scopes

let rec extend symtbl (x : id) (info : symbol_info) =
  match symtbl.scopes with
  | [] -> failwith "The scope stack is empty."
  | top :: rest ->
      if Hashtbl.mem top x then
        let error_info = "Redefinition of '" ^ x ^ "'" in
        failwith error_info
      else (
        Hashtbl.replace top x info;
        symtbl.scopes <- top :: rest)

(* Check whether x is defined in current scope. *)
let is_defined symtbl x : bool =
  match symtbl.scopes with [] -> false | top :: _ -> Hashtbl.mem top x

let typ_mismatch (t1 : typ) (t2 : typ) =
  let error_info =
    "This expression has type " ^ string_of_type t1
    ^ " but an expression was expected of type " ^ string_of_type t2
  in
  failwith error_info

let rec lookup_global symtbl x =
  match Hashtbl.find_opt (get_global_scope symtbl) x with
  | Some info -> info
  | None ->
      let error_info = "Unbound variable '" ^ x ^ "'" in
      failwith error_info

and get_global_scope symtbl =
  match List.rev symtbl.scopes with
  | [] -> failwith "The scope stack is empty."
  | g :: _ -> g

(* NOTE: In fact, this function returns symbol_info *)
let rec typeof symtbl = function
  | Lit l -> typeof_lit symtbl l
  | Var x -> lookup symtbl x
  | BinOp (op, e1, e2) -> typeof_binop symtbl op e1 e2
  | Call (fn_name, params) -> typeof_call symtbl fn_name params

and typeof_call symtbl callee params =
  let length = List.length params in
  let fun_info = lookup_global symtbl callee in
  let fun_params = tarrow_length fun_info.sym_type in
  let fun_rt = getlast fun_info.sym_type in
  let params_info = List.map (fun e -> typeof symtbl e) params in
  let params_type = List.map gettyp params_info in
  let params_type' =
    List.fold_right (fun t acc -> TArrow (t, acc)) params_type fun_rt
  in
  if length <> fun_params then
    failwith
      ("This expression has " ^ string_of_int length
     ^ " arguments but the function '" ^ callee ^ "' was expected "
     ^ string_of_int fun_params ^ " arguments.")
  else if not (equal fun_info.sym_type params_type') then
    typ_mismatch params_type' fun_info.sym_type
  else { sym_type = fun_rt; is_mutable = false }

and tarrow_length t =
  let rec length_inner acc t =
    match t with TArrow (t', t2) -> length_inner (acc + 1) t2 | _ -> acc
  in
  length_inner 0 t

and gettyp record = match record with { sym_type = t; is_mutable = b } -> t

and getlast adt =
  match adt with
  | TInt -> TInt
  | TBool -> TBool
  | TUnit -> TUnit
  | TUnknown -> TUnknown
  | TArrow (t1, t2) -> getlast t2

and typeof_lit symtbl lit =
  match lit with
  | IntLit _ -> { sym_type = TInt; is_mutable = false }
  | BoolLit _ -> { sym_type = TBool; is_mutable = false }
  | UnitLit _ -> { sym_type = TUnit; is_mutable = false }

(*
 * HACK: Because we are not implemented the type inference; thus, the type of result is empty in error information.
 *)
and typeof_binop symtbl op e1 e2 =
  match op with
  | Add | Sub | Mul ->
      let info1, info2 = (typeof symtbl e1, typeof symtbl e2) in
      if info1.sym_type = info2.sym_type then
        { sym_type = info1.sym_type; is_mutable = false }
      else
        typ_mismatch
          (TArrow (info1.sym_type, TArrow (info2.sym_type, TUnknown)))
          TInt
  | Gt | Lt ->
      let info1, info2 = (typeof symtbl e1, typeof symtbl e2) in
      if info1.sym_type = info2.sym_type then
        { sym_type = TBool; is_mutable = false }
      else
        typ_mismatch
          (TArrow (info1.sym_type, TArrow (info2.sym_type, TUnknown)))
          (TArrow (TUnknown, TArrow (TUnknown, TBool)))

let rec type_check_stmt (symtbl : symbol_tbl) (ctx : ctx) (s : stmt) =
  match s with
  | Pass -> ()
  | Assign (x, e) ->
      let x_info, t1 = (typeof symtbl x, typeof symtbl e) in
      if x_info.is_mutable = true then
        if x_info.sym_type = t1.sym_type then ()
        else typ_mismatch x_info.sym_type t1.sym_type
      else failwith ("Variable '" ^ string_of_expr x ^ "' is immutable.")
  | If (e, s1, s2) ->
      let e_info = typeof symtbl e in
      if e_info.sym_type != TBool then typ_mismatch e_info.sym_type TBool
      else begin
        type_check_stmt symtbl ctx s1;
        type_check_stmt symtbl ctx s2
      end
  | While (e, s) ->
      let e_info = typeof symtbl e in
      if e_info.sym_type != TBool then typ_mismatch e_info.sym_type TBool
      else begin
        type_check_stmt symtbl ctx s
      end
  | VarDecl (t, x, e) ->
      let e_info = typeof symtbl e in
      if e_info.sym_type <> t then typ_mismatch e_info.sym_type t
      else extend symtbl x { sym_type = t; is_mutable = true }
  | Block stmt_lst ->
      (* A statement block creates a new scope; 
         thus, that enables varible shadowing *)
      enter_scope symtbl;
      List.iter (fun x -> type_check_stmt symtbl ctx x) stmt_lst;
      exit_scope symtbl
  | Return e -> (
      match ctx.ret_typ with
      | None -> failwith "This expression not in the function body."
      | Some _ ->
          let e_info = typeof symtbl e in
          ctx.ret_typ <- Some e_info.sym_type)
  | FunDecl (fn_name, lsts, rt, s_lst) -> (
      let params_typ = List.map snd lsts in (* Because (id * typ) list *)
      let params_typ' =
        List.fold_right (fun t acc -> TArrow (t, acc)) params_typ rt
      in
      extend symtbl fn_name { sym_type = params_typ'; is_mutable = false };
      enter_scope symtbl;
      ctx.ret_typ <- Some rt;
      List.iter
        (fun (name, typ) ->
          extend symtbl name { sym_type = typ; is_mutable = true })
        lsts;
      match s_lst with
      | None -> failwith "This function does not have body."
      | Some s_lst' ->
          List.iter (fun x -> type_check_stmt symtbl ctx x) s_lst';
          exit_scope symtbl)
