"""Makes portrait_check_graph.onnx, the portrait check's graph without weights
(#1372). Only needed to change the graph; a build uses the file as it is.

  python make_portrait_graph.py <JoyTag's model.onnx> portrait_check_graph.onnx

Needs onnx and onnxruntime. The model.onnx is that of fancyfeast/joytag at the
commit named in portrait_model.dart, which also makes the weights left out here:
each `<name>` of a linear layer as whole numbers from 0 to 255 with
`<name>.scale` and `<name>.zero`, and the rows of the last layer for its
`exposedTags` and `underwearTags`.
"""

import sys

import numpy
import onnx
import onnxruntime as ort
from onnx import TensorProto, helper, numpy_helper

SIDE = 448
EXPOSED = 17  # len(exposedTags); the tags after them are underwearTags.
TAGS = 22

source, target = sys.argv[1:]
model = onnx.load(source)
model.graph.input[0].type.tensor_type.shape.CopyFrom(
    helper.make_tensor_type_proto(1, [1, 3, SIDE, SIDE]).tensor_type.shape
)
# Works out the shapes, which are fixed now.
options = ort.SessionOptions()
options.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_BASIC
options.optimized_model_filepath = target
ort.InferenceSession(
    model.SerializeToString(),
    options,
    providers=["CPUExecutionProvider"],
    disabled_optimizers=["MatMulAddFusion"],
)
model = onnx.load(target)
graph = model.graph
assert {node.domain for node in graph.node} <= {"", "ai.onnx"}

floats = {i.name: i for i in graph.initializer}
left_out = set()
nodes = []
for node in graph.node:
    weight = node.input[1] if len(node.input) > 1 else ""
    if node.op_type == "MatMul" and weight in floats:
        # "/blocks.0/mlp/linear1/MatMul" is "blocks.0.mlp.linear1.weight".
        name = node.name.strip("/").replace("/MatMul", "").replace("/", ".") + ".weight"
        out = node.output[0]
        nodes += [
            helper.make_node("DynamicQuantizeLinear", [node.input[0]], [f"{out}.q", f"{out}.s", f"{out}.z"]),
            helper.make_node("MatMulInteger", [f"{out}.q", name, f"{out}.z", f"{name}.zero"], [f"{out}.i"]),
            helper.make_node("Cast", [f"{out}.i"], [f"{out}.f"], to=TensorProto.FLOAT),
            helper.make_node("Mul", [f"{out}.s", f"{name}.scale"], [f"{out}.k"]),
            helper.make_node("Mul", [f"{out}.f", f"{out}.k"], [out]),
        ]
        left_out.add(weight)
    elif node.op_type == "Gemm":
        nodes += [
            helper.make_node("Gemm", [node.input[0], "head.weight", "head.bias"], ["tags"], transB=1),
            helper.make_node("Sigmoid", ["tags"], ["sure"]),
            helper.make_node("Split", ["sure", "groups"], ["exposed", "underwear"], axis=1),
            helper.make_node("ReduceMax", ["exposed"], ["most_exposed"], axes=[1]),
            helper.make_node("ReduceMax", ["underwear"], ["most_underwear"], axes=[1]),
            helper.make_node("Concat", ["most_exposed", "most_underwear"], ["scores"], axis=1),
        ]
        left_out |= {"head.weight", "head.bias"}
    else:
        nodes.append(node)
# Every other weight has the name it was trained with, and is added as it is.
kept = [
    i
    for i in graph.initializer
    if i.name not in left_out and not i.name.startswith(("blocks.", "norm.", "patch_embeddings."))
]
# The position of each of the 28 by 28 patches: half of the 768 numbers are its
# row's and half its column's, so 28 of each are kept, not all 784.
place = next(i for i in kept if list(i.dims) == [784, 768])
kept.remove(place)
table = numpy_helper.to_array(place).reshape(28, 28, 768)
halves = [table[:, :1, :384], table[:1, :, :384], table[:, :1, 384:], table[:1, :, 384:]]
parts = []
for half in (0, 1):
    whole = table[:, :, half * 384 : (half + 1) * 384]
    small = next(h for h in halves[half * 2 : half * 2 + 2] if (whole == h).all())
    kept.append(numpy_helper.from_array(small.copy(), f"place{half}"))
    parts.append(helper.make_node("Expand", [f"place{half}", "grid"], [f"places{half}"]))
kept.append(numpy_helper.from_array(numpy.array([28, 28, 384]), "grid"))
kept.append(numpy_helper.from_array(numpy.array([784, 768]), "patches"))
nodes[:0] = [
    *parts,
    helper.make_node("Concat", ["places0", "places1"], ["places"], axis=2),
    helper.make_node("Reshape", ["places", "patches"], [place.name]),
]
kept.append(numpy_helper.from_array(numpy.array([EXPOSED, TAGS - EXPOSED]), "groups"))
used = {name for node in nodes for name in node.input}
graph_input = helper.make_tensor_value_info("pixels", 1, [1, 3, SIDE, SIDE])
for node in nodes:
    for i, name in enumerate(node.input):
        if name == "input":
            node.input[i] = "pixels"
made = helper.make_graph(
    nodes,
    "portrait_check",
    [graph_input],
    [helper.make_tensor_value_info("scores", 1, [1, 2])],
    [i for i in kept if i.name in used],
)
onnx.save(helper.make_model(made, opset_imports=[helper.make_opsetid("", 17)], ir_version=8), target)
