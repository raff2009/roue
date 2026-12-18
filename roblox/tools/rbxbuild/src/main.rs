//! rbxbuild: builds a Roblox place file (.rbxlx) from a JSON description and
//! reads place files back for verification.
//!
//! It uses the same rbx_* libraries as Rojo, so the XML written for CFrame,
//! colors, enums, UDim2 and scripts matches what Roblox Studio writes. Every
//! property name and enum item is checked against the bundled reflection
//! database, so a typo fails the build instead of producing a broken place.
//!
//! Usage:
//!   rbxbuild build <spec.json> <out.rbxlx>
//!   rbxbuild verify <file.rbxlx>

use std::collections::BTreeMap;
use std::env;
use std::fs::File;
use std::io::{BufReader, BufWriter};
use std::process::ExitCode;

use rbx_dom_weak::types::{
    CFrame, Color3, Color3uint8, ColorSequence, ColorSequenceKeypoint, ContentId, Enum, Matrix3,
    NumberRange, NumberSequence, NumberSequenceKeypoint, Ref, UDim, UDim2, Variant, Vector2,
    Vector3,
};
use rbx_dom_weak::{InstanceBuilder, WeakDom};
use rbx_reflection::{DataType, ReflectionDatabase};
use serde_json::Value;

type Db = ReflectionDatabase<'static>;

fn main() -> ExitCode {
    let args: Vec<String> = env::args().collect();
    let result = match args.get(1).map(String::as_str) {
        Some("build") if args.len() == 4 => build(&args[2], &args[3]),
        Some("verify") if args.len() == 3 => verify(&args[2]),
        _ => Err(
            "usage: rbxbuild build <spec.json> <out.rbxlx> | rbxbuild verify <file.rbxlx>"
                .to_string(),
        ),
    };
    match result {
        Ok(()) => ExitCode::SUCCESS,
        Err(message) => {
            eprintln!("rbxbuild: {message}");
            ExitCode::FAILURE
        }
    }
}

fn build(spec_path: &str, out_path: &str) -> Result<(), String> {
    let text = std::fs::read_to_string(spec_path).map_err(|e| format!("read {spec_path}: {e}"))?;
    let spec: Value = serde_json::from_str(&text).map_err(|e| format!("invalid JSON: {e}"))?;
    let services = spec
        .get("services")
        .and_then(Value::as_array)
        .ok_or("spec.services must be an array")?;

    let db = rbx_reflection_database::get_bundled();
    let mut dom = WeakDom::new(InstanceBuilder::new("DataModel"));
    let root = dom.root_ref();
    let mut top_level = Vec::new();
    let mut count = 0usize;
    for service in services {
        top_level.push(insert_node(&mut dom, root, service, db, &mut count)?);
    }

    let file = File::create(out_path).map_err(|e| format!("create {out_path}: {e}"))?;
    rbx_xml::to_writer_default(BufWriter::new(file), &dom, &top_level)
        .map_err(|e| format!("encode {out_path}: {e}"))?;
    println!("rbxbuild: wrote {out_path} ({count} instances, {} services)", top_level.len());
    Ok(())
}

fn insert_node(
    dom: &mut WeakDom,
    parent: Ref,
    node: &Value,
    db: &Db,
    count: &mut usize,
) -> Result<Ref, String> {
    let class = node
        .get("class")
        .and_then(Value::as_str)
        .ok_or("every node needs a \"class\" string")?;
    let mut builder = InstanceBuilder::new(class);
    if let Some(name) = node.get("name").and_then(Value::as_str) {
        builder = builder.with_name(name);
    }
    if let Some(props) = node.get("props").and_then(Value::as_object) {
        for (key, spec) in props {
            let value = parse_value(db, class, key, spec).map_err(|e| format!("{class}.{key}: {e}"))?;
            builder = builder.with_property(key.as_str(), value);
        }
    }
    let reference = dom.insert(parent, builder);
    *count += 1;
    if let Some(children) = node.get("children").and_then(Value::as_array) {
        for child in children {
            insert_node(dom, reference, child, db, count)?;
        }
    }
    Ok(reference)
}

/// Finds a property descriptor on a class or on one of its superclasses.
fn find_property<'a>(
    db: &'a Db,
    class: &str,
    key: &str,
) -> Option<&'a rbx_reflection::PropertyDescriptor<'static>> {
    let mut current = db.classes.get(class)?;
    loop {
        if let Some(property) = current.properties.get(key) {
            return Some(property);
        }
        current = db.classes.get(current.superclass?)?;
    }
}

fn number(value: &Value) -> Result<f64, String> {
    value
        .as_f64()
        .ok_or_else(|| format!("number expected, got {value}"))
}

fn numbers(value: &Value, expected: usize) -> Result<Vec<f64>, String> {
    let items = value.as_array().ok_or("array of numbers expected")?;
    if items.len() != expected {
        return Err(format!("expected {expected} numbers, got {}", items.len()));
    }
    items.iter().map(number).collect()
}

/// Reads a flat array of keypoints (`stride` numbers each). A sequence needs at
/// least two keypoints, as Roblox requires.
fn keypoint_numbers(value: &Value, stride: usize, what: &str) -> Result<Vec<f64>, String> {
    let items = value
        .as_array()
        .ok_or_else(|| format!("{what}: array of numbers expected"))?;
    if items.len() % stride != 0 || items.len() < 2 * stride {
        return Err(format!(
            "{what}: needs at least 2 keypoints of {stride} numbers each"
        ));
    }
    items.iter().map(number).collect()
}

/// Converts a `[type, args...]` JSON pair into a typed Roblox value.
///
/// Supported: bool, string, protectedstring (scripts), float, int, vec2, vec3,
/// color3 (0-1 floats), color3uint8 (0-255), cframe (position + right, up,
/// back axes), udim2 (xs, xo, ys, yo), numberrange, numbersequence
/// ([time, value, envelope] per keypoint), colorsequence ([time, r, g, b] per
/// keypoint), content, enum (name, item).
fn parse_value(db: &Db, class: &str, key: &str, spec: &Value) -> Result<Variant, String> {
    let items = spec.as_array().ok_or("expected [type, value]")?;
    let kind = items
        .first()
        .and_then(Value::as_str)
        .ok_or("missing type tag")?;
    let property = find_property(db, class, key)
        .ok_or_else(|| format!("unknown property {key} on class {class}"))?;

    if kind == "enum" {
        let enum_name = items
            .get(1)
            .and_then(Value::as_str)
            .ok_or("enum needs a name")?;
        let item = items
            .get(2)
            .and_then(Value::as_str)
            .ok_or("enum needs an item")?;
        match &property.data_type {
            DataType::Enum(actual) if *actual == enum_name => {}
            other => return Err(format!("property {key} has type {other:?}, not enum {enum_name}")),
        }
        let value = db
            .enums
            .get(enum_name)
            .and_then(|descriptor| descriptor.items.get(item))
            .copied()
            .ok_or_else(|| format!("unknown enum item {enum_name}.{item}"))?;
        return Ok(Variant::Enum(Enum::from_u32(value)));
    }

    let arg = |index: usize| -> Result<&Value, String> {
        items
            .get(index)
            .ok_or_else(|| format!("{kind} needs argument {index}"))
    };
    match kind {
        "bool" => Ok(Variant::Bool(arg(1)?.as_bool().ok_or("bool expected")?)),
        "string" | "protectedstring" => Ok(Variant::String(
            arg(1)?.as_str().ok_or("string expected")?.to_string(),
        )),
        "float" => Ok(Variant::Float32(number(arg(1)?)? as f32)),
        "int" => Ok(Variant::Int32(number(arg(1)?)? as i32)),
        "vec2" => {
            let n = numbers(arg(1)?, 2)?;
            Ok(Variant::Vector2(Vector2::new(n[0] as f32, n[1] as f32)))
        }
        "vec3" => {
            let n = numbers(arg(1)?, 3)?;
            Ok(Variant::Vector3(Vector3::new(n[0] as f32, n[1] as f32, n[2] as f32)))
        }
        "color3" => {
            let n = numbers(arg(1)?, 3)?;
            Ok(Variant::Color3(Color3::new(n[0] as f32, n[1] as f32, n[2] as f32)))
        }
        "color3uint8" => {
            let n = numbers(arg(1)?, 3)?;
            Ok(Variant::Color3uint8(Color3uint8::new(n[0] as u8, n[1] as u8, n[2] as u8)))
        }
        "cframe" => {
            // [px, py, pz, rightX, rightY, rightZ, upX, upY, upZ, backX, backY, backZ]
            let n = numbers(arg(1)?, 12)?;
            let right = [n[3], n[4], n[5]];
            let up = [n[6], n[7], n[8]];
            let back = [n[9], n[10], n[11]];
            // rbx_types stores matrix rows in x/y/z, and RightVector is the first
            // column (R00, R10, R20), so each row mixes one axis component.
            let orientation = Matrix3::new(
                Vector3::new(right[0] as f32, up[0] as f32, back[0] as f32),
                Vector3::new(right[1] as f32, up[1] as f32, back[1] as f32),
                Vector3::new(right[2] as f32, up[2] as f32, back[2] as f32),
            );
            let position = Vector3::new(n[0] as f32, n[1] as f32, n[2] as f32);
            Ok(Variant::CFrame(CFrame::new(position, orientation)))
        }
        "udim2" => {
            let n = numbers(arg(1)?, 4)?;
            Ok(Variant::UDim2(UDim2::new(
                UDim::new(n[0] as f32, n[1] as i32),
                UDim::new(n[2] as f32, n[3] as i32),
            )))
        }
        "numberrange" => {
            let n = numbers(arg(1)?, 2)?;
            Ok(Variant::NumberRange(NumberRange::new(n[0] as f32, n[1] as f32)))
        }
        "numbersequence" => {
            let n = keypoint_numbers(arg(1)?, 3, "numbersequence")?;
            let keypoints = n
                .chunks(3)
                .map(|k| NumberSequenceKeypoint::new(k[0] as f32, k[1] as f32, k[2] as f32))
                .collect();
            Ok(Variant::NumberSequence(NumberSequence { keypoints }))
        }
        "colorsequence" => {
            let n = keypoint_numbers(arg(1)?, 4, "colorsequence")?;
            let keypoints = n
                .chunks(4)
                .map(|k| {
                    let color = Color3::new(k[1] as f32, k[2] as f32, k[3] as f32);
                    ColorSequenceKeypoint::new(k[0] as f32, color)
                })
                .collect();
            Ok(Variant::ColorSequence(ColorSequence { keypoints }))
        }
        "content" => Ok(Variant::ContentId(ContentId::from(
            arg(1)?.as_str().ok_or("content URL expected")?.to_string(),
        ))),
        other => Err(format!("unknown value type {other}")),
    }
}

fn path_of(dom: &WeakDom, reference: Ref) -> String {
    let mut parts = Vec::new();
    let mut current = dom.get_by_ref(reference);
    while let Some(instance) = current {
        parts.push(instance.name.clone());
        current = if instance.parent().is_none() {
            None
        } else {
            dom.get_by_ref(instance.parent())
        };
    }
    parts.reverse();
    parts.join("/")
}

fn verify(path: &str) -> Result<(), String> {
    let file = File::open(path).map_err(|e| format!("open {path}: {e}"))?;
    let dom = rbx_xml::from_reader_default(BufReader::new(file))
        .map_err(|e| format!("decode {path}: {e}"))?;

    let mut class_counts: BTreeMap<String, usize> = BTreeMap::new();
    let mut scripts = Vec::new();
    let mut probes = Vec::new();
    for instance in dom.descendants() {
        let class = instance.class.as_str().to_string();
        *class_counts.entry(class.clone()).or_default() += 1;

        if matches!(class.as_str(), "Script" | "LocalScript" | "ModuleScript") {
            let mut length = 0usize;
            for (key, value) in &instance.properties {
                if key.as_str() == "Source" {
                    if let Variant::String(text) = value {
                        length = text.len();
                    }
                }
            }
            scripts.push(format!(
                "  {:<12} {:>7} bytes  {}",
                class,
                length,
                path_of(&dom, instance.referent())
            ));
        }

        if instance.name.starts_with("Probe") {
            let mut details = Vec::new();
            for (key, value) in &instance.properties {
                let wanted = matches!(
                    key.as_str(),
                    "CFrame" | "Size" | "Color" | "Material" | "Shape" | "Anchored"
                );
                if wanted {
                    details.push(format!("{}={:?}", key.as_str(), value));
                }
            }
            probes.push(format!("  {} [{}]\n    {}", path_of(&dom, instance.referent()), class, details.join("\n    ")));
        }
    }

    println!("classes ({} distinct):", class_counts.len());
    for (class, count) in &class_counts {
        println!("  {class:<24} {count}");
    }
    println!("scripts ({}):", scripts.len());
    for line in &scripts {
        println!("{line}");
    }
    if !probes.is_empty() {
        println!("probes:");
        for line in &probes {
            println!("{line}");
        }
    }
    println!("rbxbuild: {path} decodes cleanly");
    Ok(())
}
