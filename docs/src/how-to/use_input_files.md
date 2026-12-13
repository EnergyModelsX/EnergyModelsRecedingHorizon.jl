# [Use input files](@id how_to-inp)

The types of `EnergyModelsRecedingHorizon` can be read from the YAML and CSV input files of [`EnergyModelsInputs`](https://energymodelsx.github.io/EnergyModelsInputs.jl/stable/).
This is implemented in the package extension `EMInpExt`, which is loaded if both `EnergyModelsRecedingHorizon` and `EnergyModelsInputs` are loaded.
The extension adds support for all introduced types.
`TransInitData` requires in addition that `EnergyModelsGeography` is loaded.

The example *[`storage_end_value_input.jl`](https://github.com/EnergyModelsX/EnergyModelsRecedingHorizon.jl/blob/main/examples/storage_end_value_input.jl)* reads the case of the example `storage_end_value.jl` from input files.
The fields are described in tables with the columns and kinds explained in the *[introduction to the field reference](@extref EnergyModelsInputs fields-intro)* of `EnergyModelsInputs`.
The YAML snippets on this page show the entries of extension data within an element of a case file, of a transmission mode in the file `transmission_modes.yml`, and of future values within the key `future_values` of a case file.
The additional kinds and mappings of the extension are explained in the Section *[Kinds](@ref how_to-inp-kinds)*.
Writing input files is not implemented for receding horizon models: the function `create_input_files` throws an `ArgumentError` for a [`RecHorOperationalModel`](@ref).

!!! note "Function usage"
    The receding horizon functionality works differently compared to the other packages.
    It is hence advised not to call the function [`setup_case_model`](@extref EnergyModelsInputs.setup_case_model) as the created JuMP model is not utilized within the receding horizon framework.
    Instead, you should call the function [`setup_case`](@extref EnergyModelsInputs.setup_case) which only creates the [`EnergyModel`](@extref EnergyModelsBase lib-pub-mod_data-types) and the [`Case`](@extref EnergyModelsBase lib-pub-case) types.

## Index

```@contents
Pages = [
    "use_input_files.md",
]
Depth = 2:3
```

## [Kinds](@id how_to-inp-kinds)

The extension uses the kinds explained in the Section *[Kinds](@extref EnergyModelsInputs fields-shared-kinds)* of the introduction to the field reference of `EnergyModelsInputs` and in addition the following kinds:

| Kind | Accepted YAML value | Resulting Julia value |
| :--- | :--- | :--- |
| `{string: number}` | A dictionary with variable names as keys and numbers as values | A `Dict{Symbol, <:Real}` |
| `{id(node): profile}` | A dictionary with node `id`s as keys and `profile`s as values | A `Vector{<:ElementValue}` |
| `element` | The fields of a sub-element with an additional indent | The created sub-element |
| `[element]` | An array of sub-elements, each given through its fields | A `Vector` of the created sub-elements |

### [Variable dictionaries](@id how_to-inp-kinds-var)

A dictionary of the kind `{string: number}` assigns a value to variables of the optimization model.
The keys are the names of the variables without the leading colon, *e.g.*, `cap_use` or `stor_level`.
They are converted to `Symbol`s.

### [Node dictionaries](@id how_to-inp-kinds-node)

A dictionary of the kind `{id(node): profile}` assigns a value to individual nodes.
The keys are matched against the node `id`s as described in the Section *[Ids and dictionaries](@extref EnergyModelsInputs fields-shared-kinds-id)* of `EnergyModelsInputs`.
Each value is either a number or a `profile`, and the resulting pairs of node and value are stored as [`ElementValue`](@ref)s.

### [Sub-elements](@id how_to-inp-kinds-elem)

A sub-element is a part of an element that has its own fields, *e.g.*, an individual cut of a `StorageValueCuts`.
The fields of the sub-element are described in a separate table below the table of the element.
The kind `[element]` is an array in which each entry starts with a dash (`-`) followed by the fields of the sub-element.

### [Mappings](@id how_to-inp-kinds-enum)

The extension registers `InitialData` and `TransInitialData` in `EXTDATA_MAP` and `RecedingAccumulating` in `STORAGEBEHAVIOR_MAP`, as described in the Section *[Mappings](@extref EnergyModelsInputs fields-shared-kinds-enum)* of the introduction to the field reference of `EnergyModelsInputs`.
It introduces in addition the mapping `FUTURE_VALUE_MAP` for the field `type` of the future values with the strings `TypeFutureValue` and `StorageValueCuts`.
The mapping is only available if both `EnergyModelsRecedingHorizon` and `EnergyModelsInputs` are loaded.
The field `element` of the future values uses the mapping `ELEMENT_MAP` of `EnergyModelsInputs` with the strings `Node`, `Link`, and, if `EnergyModelsGeography` is loaded, `Area`.

## [Receding horizon operational model](@id how_to-inp-rec_hor_op_model)

The receding horizon model type [`RecHorOperationalModel`](@ref) uses the same fields in the file `global_data.yml` as an `OperationalModel`, as described for `EnergyModelsBase` in the Section *[Energy models](@extref EnergyModelsInputs fields-emb-model)* of `EnergyModelsInputs`.
The only difference is that you provide `RecHorOperationalModel` as model type to the function [`setup_case`](@extref EnergyModelsInputs.setup_case).

## [Initial data](@id how_to-inp-init_data)

The individual fields of an [`InitData`](@ref) extension data are described in more detail in the Section *[Initialization settings](@ref how_to-adapt_elem-init)*.
Initial data provide the values of variables at the beginning of the analysis.
They are added to a node through the value `InitialData` in the field `additional_data`.
Transmission modes use the value `TransInitialData` instead, see the Section *[Transmission initial data](@ref how_to-inp-trans_init_data)*.

| Field | Parameter | Description |
| :--- | :--- | :--- |
| `initial_data_value` | `init_val_dict` | Initial values of the variables with the variable names as keys, *e.g.*, `stor_level`. **Kind:** `{string: number}` **Restrictions:** only with a `RecHorOperationalModel`, ignored with a warning for other model types. |

```yaml
co2_storage:
  # Further fields of the node
  additional_data: [InitialData]
  initial_data_value:
    stor_level: 5
```

## [Transmission initial data](@id how_to-inp-trans_init_data)

The individual fields of a [`TransInitData`](@ref EMGExt.TransInitData) extension data are described in more detail in the Section *[EnergyModelsGeography extension](@ref how_to-use_emrh-EMGExt)*.
Transmission initial data provide the values of variables of a transmission mode at the beginning of the analysis, *e.g.*, the initial linepack of a `PipeLinepackSimple`.
They are added to a transmission mode through the value `TransInitialData` in the field `additional_data`.

| Field | Parameter | Description |
| :--- | :--- | :--- |
| `initial_data_value` | `init_val_dict` | Initial values of the variables with the variable names as keys, *e.g.*, `linepack_stor_level`. **Kind:** `{string: number}` **Restrictions:** only with a `RecHorOperationalModel`, ignored with a warning for other model types; requires that `EnergyModelsGeography` is loaded, otherwise an `ArgumentError` is thrown. |

An example for the introduction of transmission initial data is given by the following YAML excerpt of a transmission mode:

```yaml
linepack:
  type: PipeLinepackSimple
  # Further fields of the transmission mode
  additional_data: [TransInitialData]
  initial_data_value:
    linepack_stor_level: 5
```

## [Receding accumulating](@id how_to-inp-rec_acc)

The storage behavior [`RecedingAccumulating`](@ref) is registered in `STORAGEBEHAVIOR_MAP`.
It can hence be used with the value `RecedingAccumulating` in the field `storage_behavior` of storage nodes, as described in the Section *[Storage behavior](@extref EnergyModelsInputs fields-shared-stor-behav)* of `EnergyModelsInputs`.
It does not require additional fields.

## [Future values](@id how_to-inp-fv)

The *[future value types](@ref lib-pub-fut_val)* are defined in the case file below the top-level key `future_values`, similar to `areas` and `transmissions` *[as described in the corresponding section](@extref EnergyModelsInputs man-format-yaml-case)* of `EnergyModelsInputs`.
The key of each future value is used as the id of a `StorageValueCuts`.
The future values are created after all other elements of the case, as they can only receive elements that were created before them.

!!! warning "Future values of abstract elements"
    The implementation allows in theory to assign a future value to the subtypes of [`AbstractElement`](@extref EnergyModelsBase.AbstractElement) registered in `ELEMENT_MAP`, that is `Node`, `Link`, or `Area`.
    It is however in the current stage limited by the implementation in `EnergyModelsRecedingHorizon` which only allows for assigning a future value to variables of `Node`s.
    Other elements can be used by new future value types, as described in the Section *[Use input files for new types](@ref how_to-inp-ext)*.

### [Storage end values](@id how_to-inp-stor_val_cuts)

The individual fields of a [`StorageValueCuts`](@ref) future value are described in more detail in the Section *[Storage end values](@ref man-fv-sev)*.
The future value is calculated from a set of cuts on the storage levels of the given nodes.

| Field | Parameter | Description |
| :--- | :--- | :--- |
| `type` | `-` | Type of the future value given as the name of the composite type, here `StorageValueCuts`. **Kind:** `enum(FUTURE_VALUE_MAP)` |
| `time` | `time` | Time at which the cuts are valid relative to the start of the operational period. **Kind:** `integer` |
| `weight` | `weight` | Weight of the cuts in the objective function, *e.g.*, if the end of the optimization horizon lies between two sets of cuts. **Kind:** `number` |
| `time_weight` | `time_weight` | Weight of the cuts in the objective function due to the elapsed time. The value is overwritten when running the model. **Kind:** `number` **Optional:** a value of 1 is used if the field is not provided. |
| `cuts` | `cuts` | Individual [`StorageValueCut`](@ref)s of the future value, provided either as an array with one entry for each cut or as a sub-element pointing to two CSV files, as described below. **Kind:** `[element]` or `element` |

The array approach states each cut explicitly as an entry of the array with the following fields:

| Field | Parameter | Description |
| :--- | :--- | :--- |
| `coefficients` | `coeffs` | Cut coefficients with the ids of the storage nodes as keys and the coefficients as values. **Kind:** `{id(node): profile}` **Restrictions:** only `Storage` nodes. |
| `bound` | `rhs` | Right hand side constant of the cut. **Kind:** `number` |

The CSV approach provides all cuts through two CSV files with the following fields:

| Field | Parameter | Description |
| :--- | :--- | :--- |
| `coefficients` | `coeffs` | Path to the CSV file with the cut coefficients. The file has the columns `cut` with the identifier of the cut, `element` with the id of the storage node, and `value` with the coefficient as number or as path to a CSV file of a `profile`. A cut can have several rows for different storage nodes. **Kind:** `string` **Restrictions:** only `Storage` nodes in the column `element`. |
| `bounds` | `rhs` | Path to the CSV file with the right hand side constants. The file has the columns `cut` with the identifier of the cut and `value` with the right hand side constant. **Kind:** `string` |

The column `cut` links the rows of both CSV files.

!!! warning "Representation of the cuts"
    While both approaches are working, it is important that you 1) utilize the correct headers and 2) be certain about your value for the cut.
    It is advised to look at the example *[`storage_end_value_input.jl`](https://github.com/EnergyModelsX/EnergyModelsRecedingHorizon.jl/blob/main/examples/storage_end_value_input.jl)* to understand how the input should be structured.
    Both approaches are included within the example.

An example for the introduction of a storage value cuts is given by the following YAML excerpt:

```yaml
future_values:
  time_0:
    type: StorageValueCuts
    time: 0
    weight: 1
    cuts:
      - coefficients:
          co2_storage: -50
        bound: 0
      - coefficients:
          co2_storage: -40
        bound: 250
```

This excerpt provides storage value cuts with the id `time_0` that are valid at time step 0, correspond to `Node`s as `AbstractElement`s, and have a weight of 1.
Two individual cuts are provided for the set of cuts given by the following inequality equations:

```math
\begin{aligned}
    \texttt{future\_value}[v] -50 \times \texttt{stor\_level}[co2\_storage,t_{end}] & \leq 0 \\
    \texttt{future\_value}[v] -40 \times \texttt{stor\_level}[co2\_storage,t_{end}] & \leq 250
\end{aligned}
```

!!! tip
    The actual equations and concept of storage end values are explained in the Section *[Storage end values](@ref man-fv-sev)*.

### [Type end values](@id how_to-inp-type_fut_val)

The individual fields of a [`TypeFutureValue`](@ref) are described in more detail in the Section *[Type end values](@ref man-fv-tev)*.
The future value assigns a value to variables of all elements of a given type in the last operational period.

| Field | Parameter | Description |
| :--- | :--- | :--- |
| `type` | `-` | Type of the future value given as the name of the composite type, here `TypeFutureValue`. **Kind:** `enum(FUTURE_VALUE_MAP)` |
| `element` | `-` | Subtype of `AbstractElement` of the element type. **Kind:** `enum(ELEMENT_MAP)` **Restrictions:** `Node`, as `EnergyModelsRecedingHorizon` only supports type future values for nodes. **Optional:** `Node` is used if the field is not provided. |
| `element_type` | `element_type` | Type of the elements to which the future value applies given as the name of the composite type, *e.g.*, `RefSink`. **Kind:** `enum(NODE_MAP)` |
| `future_value` | `val_dict` | Values used in the future value calculation with the variable names as keys. **Kind:** `{string: number}` **Restrictions:** variables indexed over the element as first index and the operational period as second index. |

An example for the introduction of a type end values is given by the following YAML excerpt:

```yaml
future_values:
  sink_type:
    type: TypeFutureValue
    element_type: RefSink
    future_value:
      cap_use: 10
```

This excerpt results in an end value for all `RefSink` subtypes for the variable ``\texttt{cap\_use}``.
This implies that the utilization of a `RefSink` in the last operational period is penalized by a value of 10.

```math
\texttt{future\_value}[v] = \sum_{n \in N^{\text{RefSink}}} 10 \texttt{cap\_use}(n, last(t))
```

!!! warning "Possible variables"
    As outlined in the Section *[Type end values](@ref man-fv-tev)*, it is only possible to provide variables that are indexed over the `AbstractElement` as first index and the operational period for the second index.
    Other variables cannot be assigned a future value using this type.

## [Use input files for new types](@id how_to-inp-ext)

The module of the extension is accessible through `Base.get_extension(EnergyModelsRecedingHorizon, :EMInpExt)` if both packages are loaded.
It includes the mapping `FUTURE_VALUE_MAP` and the functions for creating the future values.
New types of other packages require their own extension of `EnergyModelsInputs`, as described in *[Extend to work with other packages](https://energymodelsx.github.io/EnergyModelsInputs.jl/stable/extensions/general/)*:

- A new [`AbstractInitData`](@ref) type requires its registration in `EXTDATA_MAP` and a method for the function `create_single_data` of `EnergyModelsInputs`.
  The methods of the extension create the initial data only for a [`RecHorOperationalModel`](@ref) and ignore it with a warning for other model types.
- A new storage behavior based on `RecedingAccumulating` requires its registration in `STORAGEBEHAVIOR_MAP`.

### [Future values](@id how_to-inp-ext-fv)

The collection `future_values` of the case file is read by the element description `FutureValueDesc` of the extension.
It is registered in the mapping `ELEMENTDESC_MAP` of `EnergyModelsInputs` with the key `future_values`.
It requires that nodes are created and it is placed after the nodes, links, areas, and transmission corridors in the `Case` through its element order of 30, as described in *[Add element collections](https://energymodelsx.github.io/EnergyModelsInputs.jl/stable/how-to/add-element-collection/)* of `EnergyModelsInputs`.
The function `get_future_value` returns the future value data of a `FutureValueDesc`, of a case description, or of the case data.
For each entry of the collection, the extension calls the function

```julia
create_single_future_value(
    fv_type::Type{<:FutureValue},
    id,
    fv_data::Dict,
    𝒳ᵛᵉᶜ::Vector{Vector},
    case_data::EnergyModelsInputs.AbstractCaseData,
    storyline::AbstractStoryline,
    modeltype::EnergyModel,
)
```

with the type registered in `FUTURE_VALUE_MAP` for the field `type`.
The argument `𝒳ᵛᵉᶜ` includes all element vectors created before the future values.
The function returns the future value and the vector of its couplings, *e.g.*, `[[get_future_value, get_nodes]]`.

A new future value type requires hence

1. its registration in `FUTURE_VALUE_MAP` and
2. a method for the function `create_single_future_value`.

The following functions can be used in the new method:

- The function `element_accessor` of `EnergyModelsInputs` returns for a supertype registered in `ELEMENT_MAP` the function for the coupling, *e.g.*, `get_nodes`, and the function `element_type_map` the mapping of the type strings of the elements, *e.g.*, `NODE_MAP`.
- The function `create_stor_val_cuts(cuts_data, 𝒩, case_data)` of the extension returns the vector of [`StorageValueCut`](@ref)s for the nodes `𝒩` from the field `cuts`, given either as array (`Vector`) or as paths to the CSV files (`Dict`), as described in the Section *[Storage end values](@ref how_to-inp-stor_val_cuts)*.

The following example shows the methods for a new future value type `MyFutureValue` with the fields `id`, `elements`, and `value`:

```julia
const EMRHInpExt = Base.get_extension(EnergyModelsRecedingHorizon, :EMInpExt)

function EMRHInpExt.create_single_future_value(
    fv_type::Type{MyFutureValue},
    id,
    fv_data::Dict,
    𝒳ᵛᵉᶜ::Vector{Vector},
    case_data::EnergyModelsInputs.AbstractCaseData,
    storyline::AbstractStoryline,
    modeltype::EnergyModel,
)
    # Identify the elements given by the field `element`
    el_type = EnergyModelsInputs.ELEMENT_MAP[fv_data["element"]]
    𝒳 = only(filter(𝒳 -> isa(𝒳, Vector{<:el_type}), 𝒳ᵛᵉᶜ))

    # Create the future value and the corresponding coupling
    v = MyFutureValue(id, 𝒳, fv_data["value"])
    return v, [[get_future_value, EnergyModelsInputs.element_accessor(el_type)]]
end

EMRHInpExt.FUTURE_VALUE_MAP["MyFutureValue"] = MyFutureValue
```

The registration in `FUTURE_VALUE_MAP` must be placed in the function `__init__` of the module, if the methods are part of a package.
The new type can then be used in the case file:

```yaml
future_values:
  my_value:
    type: MyFutureValue
    element: Link
    value: 10
```
