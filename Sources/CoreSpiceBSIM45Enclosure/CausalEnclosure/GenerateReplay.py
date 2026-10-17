#!/usr/bin/env python3
"""Generate a checked Native replay from the pinned, typed BSIM45 C source."""

import argparse
import collections
import hashlib
import json
import pathlib
import posixpath
import os
import re
import resource
import subprocess
import tempfile
import time


FILES = {
    "b4set.c": ["cs_bsim45_setup"],
    "b4temp.c": ["cs_bsim45_DioIjthVjmEval", "cs_bsim45_temp"],
    "b4geo.c": ["cs_bsim45_NumFingerDiff", "cs_bsim45_PAeffGeo", "cs_bsim45_RdseffGeo",
                "cs_bsim45_RdsEndIso", "cs_bsim45_RdsEndSha"],
    "b4check.c": ["cs_bsim45_checkModel"],
    "b4par.c": ["cs_bsim45_param"],
    "b4mpar.c": ["cs_bsim45_mParam"],
    "b4ld.c": ["cs_bsim45_load", "cs_bsim45_polyDepletion"],
    "PreparationOwner.c": ["selector_valid", "seed_exact_bias", "static_pair", "static_charge"],
}
RECORDS = ("sBSIM4instance", "bsim4SizeDependParam", "sBSIM4model")
PINNED = tuple("""
Kernel/PreparationOwner.c
Kernel/ac_evaluation.inc
Kernel/admission.inc
Kernel/b4.c
Kernel/b4acld.c
Kernel/b4check.c
Kernel/b4geo.c
Kernel/b4ld.c
Kernel/b4mpar.c
Kernel/b4noi.c
Kernel/b4par.c
Kernel/b4set.c
Kernel/b4temp.c
Kernel/bsim4def.h
Kernel/bsim4ext.h
Kernel/cktdefs.h
Kernel/compat.h
Kernel/complex.h
Kernel/const.h
Kernel/devdefs.h
Kernel/finite.inc
Kernel/ftedefs.h
Kernel/gendefs.h
Kernel/ifsim.h
Kernel/jobdefs.h
Kernel/noise_evaluation.inc
Kernel/noise_integration.inc
Kernel/noise_primitives.inc
Kernel/noisedef.h
Kernel/smpdefs.h
Kernel/sperror.h
Kernel/spice.h
Kernel/static_evaluation.inc
Kernel/suffix.h
Kernel/trandefs.h
Kernel/transient_evaluation.inc
Kernel/transient_integration.inc
Kernel/upstream.json
Kernel/util.h
include/CoreSpiceBSIM45.h
""".split())
SYSTEM_HEADERS = {"stddef.h", "stdint.h", "math.h", "stdio.h", "stdlib.h", "string.h", "stdarg.h", "limits.h"}
KEEP = {"kind", "name", "type", "qualType", "desugaredQualType", "inner", "opcode",
        "castKind", "value", "isArrow", "isPostfix", "referencedDecl", "isBitfield",
        "declId", "targetLabelDeclId", "id", "argType", "size", "isVariadic"}
MATH = {"exp", "log", "sqrt", "pow", "fabs", "atan"}
HOST = {"cs_bsim45_record_diagnostic", "cs_bsim45_record_fatal", "cs_bsim45_allocate_geometry",
        "SMPmakeElt", "CKTmkVolt", "cs_exact_fet_bias", "cs_exact_drain_bias",
        "cs_exact_junction_bias", "cs_bsim45_integrate", "strcmp"}


class GenerationFailure(Exception):
    pass


def digest(data):
    return hashlib.sha256(data).hexdigest()


def children(node):
    return node.get("inner", [])


def walk(node):
    yield node
    for child in children(node):
        yield from walk(child)


def qt(node):
    return node.get("type", {}).get("qualType", "")


def scalar_type(value):
    return value.replace("double", "Scalar").replace("CSBSIM45Owner", "SourceOwner").replace("CSBSIM45StaticResult", "StaticResult")


def declarator(type_name, name):
    converted = scalar_type(type_name)
    if "(" in converted or ")" in converted:
        raise GenerationFailure(f"Unsupported function declarator {type_name}")
    bracket = converted.find("[")
    if bracket >= 0:
        return converted[:bracket].rstrip() + " " + name + converted[bracket:]
    return converted + " " + name


def stream_json(data):
    decoder = json.JSONDecoder(object_hook=lambda value: {k: v for k, v in value.items() if k in KEEP})
    offset = 0
    while offset < len(data):
        while offset < len(data) and data[offset].isspace():
            offset += 1
        if offset == len(data):
            return
        node, offset = decoder.raw_decode(data, offset)
        yield node


def child_limits():
    resource.setrlimit(resource.RLIMIT_FSIZE, (100 * 1024 * 1024, 100 * 1024 * 1024))


def captured_sources(original_kernel, destination, pins):
    source_root = original_kernel.parent
    captured = {name: (source_root / name).read_bytes() for name in PINNED}
    hashes = {name: digest(data) for name, data in captured.items()}
    if hashes != pins["files"]:
        raise GenerationFailure("Canonical source hashes differ from the admitted source lock")
    for name, data in captured.items():
        for line in data.decode().splitlines():
            if not re.match(r"^\s*#\s*include\b", line):
                continue
            match = re.fullmatch(r'\s*#\s*include\s*([<"])([^>"]+)[>"]\s*(?://.*)?', line)
            if match is None:
                raise GenerationFailure(f"Unsupported include directive in {name}")
            opening, dependency = match.groups()
            if opening == '"':
                relative = posixpath.normpath(posixpath.join(posixpath.dirname(name), dependency))
                if relative not in captured:
                    raise GenerationFailure(f"Unpinned local include {dependency} in {name}")
            elif dependency not in SYSTEM_HEADERS:
                raise GenerationFailure(f"Unadmitted system include {dependency} in {name}")
        output = destination / name
        output.parent.mkdir(parents=True, exist_ok=True)
        output.write_bytes(data)
        output.chmod(0o444)
    capture = {"originalRoot": str(source_root), "originalKernel": str(original_kernel),
               "capturedRoot": str(destination), "files": hashes,
               "identitySHA256": digest(json.dumps(hashes, sort_keys=True, separators=(",", ":")).encode())}
    return hashes, capture


def compiler_environment():
    environment = os.environ.copy()
    for name in ("CPATH", "C_INCLUDE_PATH", "CPLUS_INCLUDE_PATH", "OBJC_INCLUDE_PATH", "SDKROOT"):
        environment.pop(name, None)
    return environment


def ast(clang, source, name_filter, timeout):
    command = [clang, "-x", "c", "-std=gnu17", "-fsyntax-only", "-Wno-deprecated-non-prototype",
               "-Xclang", "-ast-dump=json", "-Xclang", "-ast-dump-filter=" + name_filter, str(source)]
    started = time.monotonic()
    with tempfile.TemporaryFile() as output, tempfile.TemporaryFile() as diagnostics:
        result = subprocess.run(command, stdout=output, stderr=diagnostics, timeout=timeout,
                                preexec_fn=child_limits, env=compiler_environment())
        diagnostics.seek(0)
        stderr = diagnostics.read().decode()
        if result.returncode:
            raise GenerationFailure(f"Clang AST failed ({result.returncode}) for {source.name}: {stderr[:4000]}")
        output.seek(0)
        data = output.read().decode()
    receipt = {"command": command, "seconds": time.monotonic() - started,
               "exitCode": result.returncode, "astBytes": len(data.encode()),
               "astSHA256": digest(data.encode()), "diagnostics": stderr}
    return list(stream_json(data)), receipt


def audit_convergence(function):
    """Admit only the pinned load's non-observable convergence subtree."""
    if function.get("kind") != "FunctionDecl" or function.get("name") != "cs_bsim45_load":
        raise GenerationFailure("Convergence audit requires the canonical load function")
    locals_written = {"Idtot", "Ibtot", *("tol" + str(n) for n in range(7))}
    def references(node):
        return {x.get("referencedDecl", {}).get("name") for x in walk(node)
                if x.get("kind") == "DeclRefExpr"}
    def members(node):
        return {x.get("name") for x in walk(node) if x.get("kind") == "MemberExpr"}
    def assignments(node):
        return [x for x in walk(node) if x.get("kind") in {"BinaryOperator", "CompoundAssignOperator"}
                and x.get("opcode") in {"=", "+=", "-=", "*=", "/=", "%=", "&=", "|=", "^=", "<<=", ">>="}]
    candidates = []
    for node in walk(function):
        if node.get("kind") != "IfStmt" or not children(node):
            continue
        if members(children(node)[0]) != {"BSIM4off", "CKTmode"}:
            continue
        names = {x.get("referencedDecl", {}).get("name") for item in assignments(node)
                 for x in children(item)[:1] if x.get("kind") == "DeclRefExpr"}
        if locals_written <= names:
            candidates.append(node)
    if len(candidates) != 1:
        raise GenerationFailure("Missing or ambiguous canonical convergence subtree")
    scope = candidates[0]
    if len(children(scope)) != 2:
        raise GenerationFailure("Canonical convergence scope cannot have an outer else")
    allowed_members = {"BSIM4off", "CKTmode", "CKTnoncon", "BSIM4mode", "BSIM4cd", "BSIM4csub",
                       "BSIM4Igidl", "BSIM4cbd", "CKTreltol", "CKTabstol", "BSIM4cbs", "BSIM4Igisl"}
    allowed_references = locals_written | {"here", "ckt", "Check", "fabs", "cdhat", "cseshat", "Isestot",
                         "cdedhat", "Idedtot", "cgshat", "Igstot", "cgdhat", "Igdtot", "cgbhat", "Igbtot", "cbhat"}
    if members(scope) != allowed_members or references(scope) != allowed_references:
        raise GenerationFailure("Canonical convergence read set changed")
    forbidden = {"ReturnStmt", "GotoStmt", "IndirectGotoStmt", "LabelStmt", "ForStmt", "WhileStmt", "DoStmt",
                 "SwitchStmt", "BreakStmt", "ContinueStmt", "DeclStmt", "VarDecl"}
    increments, writes = 0, collections.Counter()
    for node in walk(scope):
        if node.get("kind") in forbidden:
            raise GenerationFailure("Convergence scope contains escaping control or a declaration")
        if node.get("kind") == "MemberExpr":
            base = children(node)
            expected = "ckt" if node.get("name", "").startswith("CKT") else "here"
            # A member may borrow only these original owner-local parameters.
            while len(base) == 1 and base[0].get("kind") in {"ImplicitCastExpr", "ParenExpr"}:
                base = children(base[0])
            if len(base) != 1 or base[0].get("kind") != "DeclRefExpr" or references(base[0]) != {expected}:
                raise GenerationFailure("Convergence member owner changed")
        if node.get("kind") == "CallExpr":
            if references(children(node)[0]) != {"fabs"}:
                raise GenerationFailure("Convergence scope contains an unknown call")
        if node.get("kind") == "UnaryOperator" and node.get("opcode") in {"++", "--"}:
            operand = children(node)
            if node.get("opcode") != "++" or len(operand) != 1 or operand[0].get("kind") != "MemberExpr" \
                    or operand[0].get("name") != "CKTnoncon":
                raise GenerationFailure("Convergence scope contains an unknown increment")
            increments += 1
    for node in assignments(scope):
        lhs = children(node)[0]
        name = lhs.get("referencedDecl", {}).get("name")
        if node.get("kind") != "BinaryOperator" or node.get("opcode") != "=" \
                or lhs.get("kind") != "DeclRefExpr" or name not in locals_written:
            raise GenerationFailure("Convergence scope contains an observable write")
        writes[name] += 1
    expected_writes = collections.Counter({name: 1 for name in locals_written})
    expected_writes["Idtot"] = 2
    if writes != expected_writes or increments != 4:
        raise GenerationFailure("Canonical convergence write set changed")
    flattened = list(walk(function))
    inside = {id(x) for x in walk(scope)}
    last = max(n for n, node in enumerate(flattened) if id(node) in inside)
    for node in flattened[last + 1:]:
        if node.get("kind") == "DeclRefExpr" and references(node) & locals_written:
            raise GenerationFailure("Convergence temporary reaches later observable execution")
    for node in flattened:
        if id(node) not in inside and node.get("kind") == "MemberExpr" and node.get("name") == "CKTnoncon":
            raise GenerationFailure("Convergence counter reaches execution outside its audited scope")
    return scope


def _vdseff_parts(function):
    if function.get("kind") != "FunctionDecl" or function.get("name") != "cs_bsim45_load":
        raise GenerationFailure("Vdseff audit requires the canonical load function")
    def unwrap(node):
        while node.get("kind") in {"ImplicitCastExpr", "ParenExpr", "ConstantExpr"} and len(children(node)) == 1:
            node = children(node)[0]
        return node
    candidates = []
    observables = {"Vdseff", "dVdseff_dVg", "dVdseff_dVd", "dVdseff_dVb"}
    for parent in walk(function):
        if parent.get("kind") != "CompoundStmt":
            continue
        for index, scope in enumerate(children(parent)):
            if scope.get("kind") != "IfStmt" or len(children(scope)) != 3:
                continue
            condition = unwrap(children(scope)[0])
            if condition.get("kind") != "BinaryOperator" or condition.get("opcode") != ">=":
                continue
            operands = children(condition)
            if len(operands) != 2:
                continue
            left, right = unwrap(operands[0]), unwrap(operands[1])
            if left.get("referencedDecl", {}).get("name") != "T1" or right.get("kind") != "FloatingLiteral" \
                    or float(right["value"]) != 0:
                continue
            written = {children(x)[0].get("referencedDecl", {}).get("name") for x in walk(scope)
                       if x.get("kind") == "BinaryOperator" and x.get("opcode") == "="}
            if observables <= written:
                if index < 11:
                    raise GenerationFailure("Missing Vdseff definition chain")
                candidates.append((scope, children(parent)[index - 11:index], children(parent)[index + 1:]))
    if len(candidates) != 1:
        raise GenerationFailure("Missing or ambiguous canonical Vdseff stability subtree")
    return candidates[0]


def _semantic_fingerprint(function, nodes):
    labels = {x["declId"]: x["name"] for x in walk(function) if x.get("kind") == "LabelStmt"}
    def normalize(value):
        if isinstance(value, list):
            return [normalize(x) for x in value]
        if not isinstance(value, dict):
            return value
        result = {key: normalize(item) for key, item in value.items()
                  if key not in {"id", "declId", "targetLabelDeclId", "loc", "range"}}
        if "targetLabelDeclId" in value:
            target = labels.get(value["targetLabelDeclId"])
            if target is None:
                raise GenerationFailure("Unknown Vdseff tail goto target")
            result["targetLabelName"] = target
        return result
    return digest(json.dumps(normalize(nodes), sort_keys=True, separators=(",", ":")).encode())


def audit_vdseff(function):
    """Pin the proved analytic-equivalence branch and its scratch noninterference."""
    scope, prelude, tail = _vdseff_parts(function)
    expected = (
        (prelude, "9660233dd5a10c3c441aecff9315c3a109b95bf9924fc44c37f0d07ad632c989"),
        (scope, "24902aebf5af87f574c1d91aba3e1545ec8a9888b092bac2ec24b2757d2ed784"),
        (tail, "dc55430268591de9c0280a503cf871a2c250c4cd6941f70bf40112bce8fdac31"),
    )
    for nodes, fingerprint in expected:
        if _semantic_fingerprint(function, nodes) != fingerprint:
            raise GenerationFailure("Canonical Vdseff definition, observable branch or scratch tail changed")
    return scope


def audit_vdseff_upper_bound(function):
    """Select only the source-pinned clamp after the pinned zero override."""
    audit_vdseff(function)
    _, _, tail = _vdseff_parts(function)
    # The existing semantic tail fingerprint binds both statements, their exact
    # assignments, and the absence of any intervening Vdseff write.
    return tail[1]


def audit_vdseff_difference(function):
    """Select only the pinned source subtraction for one jet range contraction."""
    audit_vdseff(function)
    _, _, tail = _vdseff_parts(function)
    return children(tail[2])[1]


class Emitter:
    def __init__(self, functions):
        self.functions = set(functions)
        self.labels = {}
        self.sites = []
        self.function = ""
        self.convergence = None
        self.vdseff_condition = None
        self.vdseff_upper_condition = None
        self.vdseff_difference = None

    def condition(self, node):
        value = self.expression(node)
        if qt(node) == "double":
            return 'replayContext.compare(Comparison::notEqual, ' + value + ', replayContext.literal(0), ' + self.site(node) + ")"
        return value

    def site(self, node):
        self.sites.append({"function": self.function, "kind": node.get("kind"),
                           "opcode": node.get("opcode"), "ordinal": len(self.sites)})
        return str(len(self.sites) - 1)

    def expression(self, node):
        kind, items = node.get("kind"), children(node)
        if kind in {"ParenExpr", "ConstantExpr"}:
            return "(" + self.expression(items[0]) + ")"
        if kind == "DeclRefExpr":
            reference = node["referencedDecl"]
            return reference["name"]
        if kind in {"IntegerLiteral", "CharacterLiteral"}:
            return node["value"]
        if kind == "FloatingLiteral":
            return 'replayContext.literal(' + float(node["value"]).hex() + ")"
        if kind == "StringLiteral":
            return node["value"]
        if kind == "MemberExpr":
            return "(" + self.expression(items[0]) + ")" + ("->" if node.get("isArrow") else ".") + node["name"]
        if kind == "ArraySubscriptExpr":
            return "(" + self.expression(items[0]) + ")[" + self.expression(items[1]) + "]"
        if kind in {"ImplicitCastExpr", "CStyleCastExpr"}:
            cast, value = node["castKind"], self.expression(items[0])
            if cast in {"LValueToRValue", "NoOp", "FunctionToPointerDecay", "ArrayToPointerDecay"}:
                return value
            if cast in {"IntegralToFloating", "FloatingCast"}:
                return 'replayContext.scalar(' + value + ")"
            if cast == "FloatingToIntegral":
                return 'replayContext.integer(' + value + ", " + self.site(node) + ")"
            if cast in {"IntegralCast", "IntegralToBoolean"}:
                return "static_cast<" + scalar_type(qt(node)) + ">(" + value + ")"
            if cast == "FloatingToBoolean":
                return 'replayContext.compare(Comparison::notEqual, ' + value + ', replayContext.literal(0), ' + self.site(node) + ")"
            if cast in {"BitCast", "NullToPointer"}:
                return "(" + scalar_type(qt(node)) + ")(" + value + ")"
            raise GenerationFailure(f"Unsupported cast {cast} in {self.function}")
        if kind in {"BinaryOperator", "CompoundAssignOperator"}:
            op = node["opcode"]
            if op in {"&&", "||"}:
                return "(" + self.condition(items[0]) + " " + op + " " + self.condition(items[1]) + ")"
            left, right = self.expression(items[0]), self.expression(items[1])
            numeric = qt(items[0]) == "double" or qt(items[1]) == "double"
            if kind == "CompoundAssignOperator":
                if numeric:
                    if any(x.get("kind") in {"CallExpr", "CompoundAssignOperator"} or
                           (x.get("kind") == "UnaryOperator" and x.get("opcode") in {"++", "--"})
                           for x in walk(items[0])):
                        raise GenerationFailure("A compound numeric lvalue has side effects")
                    method = {"+=": "add", "-=": "sub", "*=": "mul", "/=": "div"}.get(op)
                    if method is None:
                        raise GenerationFailure(f"Unsupported numeric compound {op}")
                    return "(" + left + ' = replayContext.' + method + "(" + left + ", " + right + ", " + self.site(node) + "))"
                return "(" + left + " " + op + " " + right + ")"
            if node is self.vdseff_difference:
                return 'replayContext.vdseffDifference(' + left + ", " + right + ", Vdsat, (pParam)->BSIM4delta, " + self.site(node) + ")"
            if numeric and op in {"+", "-", "*", "/"}:
                method = {"+": "add", "-": "sub", "*": "mul", "/": "div"}[op]
                return 'replayContext.' + method + "(" + left + ", " + right + ", " + self.site(node) + ")"
            if node is self.vdseff_condition:
                return 'replayContext.vdseffStability(' + left + ", " + right + ", Vdsat, (pParam)->BSIM4delta, " + self.site(node) + ")"
            if node is self.vdseff_upper_condition:
                return 'replayContext.vdseffUpperBound(' + left + ", " + right + ", Vdsat, (pParam)->BSIM4delta, " + self.site(node) + ")"
            if numeric and op in {"==", "!=", "<", "<=", ">", ">="}:
                method = {"==": "equal", "!=": "notEqual", "<": "less", "<=": "lessEqual",
                          ">": "greater", ">=": "greaterEqual"}[op]
                return 'replayContext.compare(Comparison::' + method + ", " + left + ", " + right + ", " + self.site(node) + ")"
            if op not in {"=", "+", "-", "*", "/", "%", "==", "!=", "<", "<=", ">", ">=",
                          "&&", "||", "&", "|", "^", "<<", ">>", ","}:
                raise GenerationFailure(f"Unsupported binary operator {op}")
            return "(" + left + " " + op + " " + right + ")"
        if kind == "UnaryOperator":
            op, value = node["opcode"], self.expression(items[0])
            if qt(items[0]) == "double" and op == "-":
                return 'replayContext.sub(replayContext.literal(0), ' + value + ", " + self.site(node) + ")"
            if qt(items[0]) == "double" and op == "+":
                return value
            if qt(items[0]) == "double" and op == "!":
                return 'replayContext.compare(Comparison::equal, ' + value + ', replayContext.literal(0), ' + self.site(node) + ")"
            if qt(items[0]) == "double" and op in {"++", "--"}:
                raise GenerationFailure("Unsupported floating increment")
            if op not in {"!", "-", "+", "*", "&", "++", "--", "~"}:
                raise GenerationFailure(f"Unsupported unary operator {op}")
            return "(" + (value + op if node.get("isPostfix") else op + value) + ")"
        if kind == "ConditionalOperator":
            return "(" + self.condition(items[0]) + " ? " + self.expression(items[1]) + " : " + self.expression(items[2]) + ")"
        if kind == "CallExpr":
            callee = self.expression(items[0])
            arguments = [self.expression(item) for item in items[1:]]
            if callee in MATH:
                method = {"fabs": "abs", "pow": "power", "atan": "atanZero"}.get(callee, callee)
                return 'replayContext.' + method + "(" + ", ".join(arguments + [self.site(node)]) + ")"
            if callee not in self.functions | HOST:
                raise GenerationFailure(f"Unsupported call {callee} in {self.function}")
            return callee + "(" + ", ".join(['replayContext'] + arguments) + ")"
        if kind == "UnaryExprOrTypeTraitExpr" and node.get("name") == "sizeof":
            argument = scalar_type(node.get("argType", {}).get("qualType", ""))
            return "sizeof(" + (argument if argument else self.expression(items[0])) + ")"
        if kind == "InitListExpr":
            return "{" + ", ".join(self.expression(item) for item in items) + "}"
        raise GenerationFailure(f"Unsupported expression {kind} in {self.function}")

    def variable(self, node):
        name, type_name = node["name"], qt(node)
        value = declarator(type_name, name)
        if children(node):
            if len(children(node)) != 1:
                raise GenerationFailure(f"Unexpected variable children for {name}")
            value += " = " + self.expression(children(node)[0])
        return value

    def statement(self, node, indent=0):
        if node is self.convergence:
            self.convergence = None
            try:
                body = self.statement(node, indent + 2)
            finally:
                self.convergence = node
            pad = " " * indent
            return pad + "{\n" + pad + "  auto generatedConvergenceScope = replayContext.convergenceValues();\n" + body + "\n" + pad + "}"
        kind, items, pad = node.get("kind"), children(node), " " * indent
        if kind is None:
            return ""
        if kind == "CompoundStmt":
            return "{\n" + "\n".join(self.statement(item, indent + 2) for item in items) + "\n" + pad + "}"
        if kind == "DeclStmt":
            return "\n".join(pad + self.variable(item) + ";" for item in items)
        if kind == "IfStmt":
            result = pad + "if (" + self.condition(items[0]) + ") " + self.statement(items[1], indent)
            if len(items) == 3:
                result += " else " + self.statement(items[2], indent)
            elif len(items) != 2:
                raise GenerationFailure("Unsupported C if shape")
            return result
        if kind == "ForStmt":
            if len(items) != 5 or items[1]:
                raise GenerationFailure("Unsupported for shape")
            initial = self.statement(items[0]).strip().removesuffix(";") if items[0] else ""
            condition = self.condition(items[2]) if items[2] else "true"
            update = self.expression(items[3]) if items[3] else ""
            return pad + "for (" + initial + "; " + condition + "; " + update + ") {\n" + pad + '  replayContext.iteration();\n' + self.statement(items[4], indent + 2) + "\n" + pad + "}"
        if kind == "WhileStmt":
            return pad + "while (" + self.condition(items[0]) + ") {\n" + pad + '  replayContext.iteration();\n' + self.statement(items[1], indent + 2) + "\n" + pad + "}"
        if kind == "SwitchStmt":
            return pad + "switch (" + self.expression(items[0]) + ") " + self.statement(items[1], indent)
        if kind == "CaseStmt":
            if len(items) != 2:
                raise GenerationFailure("Unsupported case range")
            return pad + "case " + self.expression(items[0]) + ":\n" + self.statement(items[1], indent + 2)
        if kind == "DefaultStmt":
            return pad + "default:\n" + self.statement(items[0], indent + 2)
        if kind == "LabelStmt":
            return pad + node["name"] + ":\n" + self.statement(items[0], indent + 2)
        if kind == "GotoStmt":
            return pad + "goto " + self.labels[node["targetLabelDeclId"]] + ";"
        if kind == "ReturnStmt":
            return pad + "return" + (" " + self.expression(items[0]) if items else "") + ";"
        if kind in {"BreakStmt", "ContinueStmt", "NullStmt"}:
            return pad + {"BreakStmt": "break;", "ContinueStmt": "continue;", "NullStmt": ";"}[kind]
        return pad + self.expression(node) + ";"

    def signature(self, node):
        type_name = qt(node)
        result = type_name[:type_name.index(" (")]
        parameters = [declarator(qt(item), item["name"]) for item in children(node) if item.get("kind") == "ParmVarDecl"]
        return scalar_type(result) + " " + node["name"] + "(" + ", ".join(['Replay& replayContext'] + parameters) + ")"

    def function_text(self, node):
        self.function = node["name"]
        self.labels = {x["declId"]: x["name"] for x in walk(node) if x.get("kind") == "LabelStmt"}
        bodies = [x for x in children(node) if x.get("kind") == "CompoundStmt"]
        if len(bodies) != 1:
            raise GenerationFailure("Expected exactly one function definition")
        self.convergence = audit_convergence(node) if self.function == "cs_bsim45_load" else None
        self.vdseff_condition = children(audit_vdseff(node))[0] if self.function == "cs_bsim45_load" else None
        self.vdseff_upper_condition = children(audit_vdseff_upper_bound(node))[0] if self.function == "cs_bsim45_load" else None
        self.vdseff_difference = audit_vdseff_difference(node) if self.function == "cs_bsim45_load" else None
        if self.convergence and any(x.get("name") == "generatedConvergenceScope" for x in walk(node)):
            raise GenerationFailure("Canonical source collides with the convergence scope name")
        return self.signature(node) + " " + self.statement(bodies[0])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--kernel", required=True, type=pathlib.Path)
    parser.add_argument("--output", required=True, type=pathlib.Path)
    parser.add_argument("--clang", default="/usr/bin/clang")
    parser.add_argument("--timeout", type=int, default=60)
    args = parser.parse_args()
    if not 1 <= args.timeout <= 60:
        raise GenerationFailure("AST timeout must be within 1...60 seconds")
    original_kernel = args.kernel.resolve()
    args.output.mkdir(parents=True, exist_ok=True)
    pins = json.loads(pathlib.Path(__file__).with_name("CanonicalSource.json").read_text())
    with tempfile.TemporaryDirectory(prefix="bsim45-source-capture-") as directory:
        destination = pathlib.Path(directory)
        hashes, capture = captured_sources(original_kernel, destination, pins)
        generate(args, destination / "Kernel", hashes, capture)


def generate(args, kernel, hashes, capture):
    functions, receipts, record_nodes = [], [], {}
    def audit():
        (args.output / "ASTAdmissionReceipt.json").write_text(json.dumps({
            "source": hashes, "sourceCapture": capture, "compiler": subprocess.check_output([args.clang, "--version"], text=True),
            "generatorSHA256": digest(pathlib.Path(__file__).read_bytes()), "commands": receipts
        }, indent=2, sort_keys=True) + "\n")
    for filename, names in FILES.items():
        roots = []
        filters = names if filename == "PreparationOwner.c" else ["cs_bsim45_"]
        for name_filter in filters:
            values, receipt = ast(args.clang, kernel / filename, name_filter, args.timeout)
            roots.extend(values)
            receipts.append(receipt)
            audit()
        for name in names:
            matches = [node for node in roots if node.get("kind") == "FunctionDecl" and node.get("name") == name
                       and any(item.get("kind") == "CompoundStmt" for item in children(node))]
            if len(matches) != 1:
                raise GenerationFailure(f"Expected one canonical definition of {name}")
            functions.append(matches[0])
    for name in RECORDS:
        roots, receipt = ast(args.clang, kernel / "b4ld.c", name, args.timeout)
        receipts.append(receipt)
        audit()
        matches = [x for x in roots if x.get("kind") == "RecordDecl" and x.get("name") == name
                   and any(y.get("kind") == "FieldDecl" for y in children(x))]
        if len(matches) != 1:
            raise GenerationFailure(f"Expected one canonical record definition {name}")
        record_nodes[name] = matches[0]
    emitter = Emitter([x["name"] for x in functions])
    if any(node.get("name") == "replayContext" for function in functions for node in walk(function)):
        raise GenerationFailure("Canonical source collides with the generated replay context name")
    field_text = ["// Generated from the admitted BSIM45 typed C records. Do not edit."]
    for name in RECORDS:
        field_text.append("struct " + name + ";")
    field_text.extend(["using BSIM4instance = sBSIM4instance;", "using BSIM4model = sBSIM4model;"])
    clear_text = ["// Generated explicit equivalent of original zeroed owner fields. Do not edit."]
    for name, node in record_nodes.items():
        field_text.append("struct " + name + " {")
        clear_text.append('void clearRecord(Replay& replayContext, ' + name + "& value) {")
        for item in children(node):
            if item.get("kind") == "RecordDecl" and item.get("name") in RECORDS and not children(item):
                continue
            if item.get("kind") != "FieldDecl":
                raise GenerationFailure(f"Unsupported record child {item.get('kind')}")
            field_type = "const char *" if item["name"] == "BSIM4version" else qt(item)
            declaration = declarator(field_type, item["name"])
            if item.get("isBitfield"):
                width = children(item)
                if len(width) != 1:
                    raise GenerationFailure("Unsupported bitfield")
                declaration += " : " + emitter.expression(width[0])
            field_text.append("  " + declaration + ";")
            field = "value." + item["name"]
            if qt(item) == "double":
                clear_text.append("  " + field + ' = replayContext.literal(0);')
            elif qt(item).startswith("double[") or qt(item).startswith("double ["):
                clear_text.append('  clearScalarArray(replayContext, ' + field + ");")
            elif "*" in qt(item):
                clear_text.append("  " + field + " = nullptr;")
            elif qt(item) == "IFuid":
                clear_text.append("  " + field + " = nullptr;")
            else:
                clear_text.append("  " + field + " = 0;")
        field_text.append("};")
        clear_text.append("}")
    body_text = ["// Generated from admitted BSIM45 typed C functions. Do not edit."]
    body_text += [emitter.signature(x) + ";" for x in functions]
    body_text += [emitter.function_text(x) for x in functions]
    emitted = {"GeneratedRecords.inc": "\n".join(field_text) + "\n",
               "GeneratedClear.inc": "\n".join(clear_text) + "\n",
               "GeneratedReplay.inc": "\n\n".join(body_text) + "\n"}
    manifest = {"schema": 1, "source": hashes, "sourceCapture": capture, "generatorSHA256": digest(pathlib.Path(__file__).read_bytes()),
                "compiler": subprocess.check_output([args.clang, "--version"], text=True),
                "commands": receipts, "sites": emitter.sites,
                "outputs": {name: digest(value.encode()) for name, value in emitted.items()}}
    args.output.mkdir(parents=True, exist_ok=True)
    for name, value in emitted.items():
        (args.output / name).write_text(value)
    (args.output / "GenerationReceipt.json").write_text(json.dumps(manifest, indent=2, sort_keys=True) + "\n")
    print(json.dumps({"functions": len(functions), "records": len(record_nodes), "sites": len(emitter.sites),
                      "outputs": {name: len(value.encode()) for name, value in emitted.items()}}, sort_keys=True))


if __name__ == "__main__":
    try:
        main()
    except (GenerationFailure, subprocess.TimeoutExpired) as error:
        raise SystemExit(str(error)) from error
