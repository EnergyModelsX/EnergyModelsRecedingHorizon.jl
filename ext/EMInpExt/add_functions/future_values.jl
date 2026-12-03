"""
    create_future_values(
        𝒳ᵛᵉᶜ::Vector{Vector},
        casedata::AbstractCaseData,
        casedesc::Union{EMInp.AbstractCaseDesc,AbstractElementDesc},
        modeltype::EnergyModel,
    )

Return the future values of the case description `casedesc` and their couplings to the
elements in `𝒳ᵛᵉᶜ`.
"""
function create_future_values(
    𝒳ᵛᵉᶜ::Vector{Vector},
    casedata::AbstractCaseData,
    casedesc::Union{EMInp.AbstractCaseDesc,AbstractElementDesc},
    modeltype::EnergyModel,
)
    # Instantiate the vector
    𝒱 = FutureValue[]
    𝒱_𝒳 = Vector{Vector{Function}}[]

    # Create all specified future values
    for (id, fv_data) ∈ get_future_value(casedesc)
        v, v_x = create_single_future_value(
            map_type(FUTURE_VALUE_MAP, fv_data, "type"),
            id,
            fv_data,
            𝒳ᵛᵉᶜ,
            casedata,
            EMInp.storyline(casedata),
            modeltype,
        )
        push!(𝒱, v)
        𝒱_𝒳 = vcat(𝒱_𝒳, v_x)
    end
    return 𝒱, convert(Vector{Vector{Function}}, unique(𝒱_𝒳))
end

"""
    create_single_future_value(
        fv_type::Type{TypeFutureValue},
        id,
        fv_data::Dict,
        𝒳ᵛᵉᶜ::Vector{Vector},
        case_data::AbstractCaseData,
        storyline::AbstractStoryline,
        modeltype::EnergyModel,
    )
    create_single_future_value(
        fv_type::Type{StorageValueCuts},
        id,
        fv_data::Dict,
        𝒳ᵛᵉᶜ::Vector{Vector},
        case_data::AbstractCaseData,
        storyline::AbstractStoryline,
        modeltype::EnergyModel,
    )

Return a future value of the type `fv_type` from the input data and its couplings to the
elements in `𝒳ᵛᵉᶜ`.

New types require a method with the type as first argument and an entry in `FUTURE_VALUE_MAP`.
"""
function create_single_future_value(
    fv_type::Type{TypeFutureValue},
    id,
    fv_data::Dict,
    𝒳ᵛᵉᶜ::Vector{Vector},
    case_data::AbstractCaseData,
    storyline::AbstractStoryline,
    modeltype::EnergyModel,
)
    # Identify the chosen element type
    el_type = map_type(EMInp.ELEMENT_MAP, get(fv_data, "element", "Node"), "element")
    el_map = EMInp.element_type_map(el_type)

    # Create the future value and the corresponding coupling
    return TypeFutureValue(
        map_type(el_map, fv_data, "element_type"),
        Dict(Symbol(k) => v for (k, v) ∈ fv_data["future_value"]),
    ), [[get_future_value, EMInp.element_accessor(el_type)]]
end
function create_single_future_value(
    fv_type::Type{StorageValueCuts},
    id,
    fv_data::Dict,
    𝒳ᵛᵉᶜ::Vector{Vector},
    case_data::AbstractCaseData,
    storyline::AbstractStoryline,
    modeltype::EnergyModel,
)
    # Create the cuts for the nodes of the case
    cuts = create_stor_val_cuts(fv_data["cuts"], get_nodes(𝒳ᵛᵉᶜ), case_data)

    # Create the future value and the corresponding coupling
    return StorageValueCuts(
        id,
        fv_data["time"],
        fv_data["weight"],
        haskey(fv_data, "time_weight") ? fv_data["time_weight"] : 1,
        cuts,
    ), [[get_future_value]]
end

"""
    create_stor_val_cuts(cuts_data::Vector, 𝒩::Vector{<:EMB.Node}, case_data::AbstractCaseData)
    create_stor_val_cuts(cuts_data::Dict, 𝒩::Vector{<:EMB.Node}, case_data::AbstractCaseData)

Return the `StorageValueCut`s of a `StorageValueCuts` from the input data, given either
inline (`Vector`) or as CSV files (`Dict`).
"""
function create_stor_val_cuts(
    cuts_data::Vector,
    𝒩::Vector{<:EMB.Node},
    case_data::AbstractCaseData,
)
    # Extract the time structure and the data path
    𝒯 = get_time_struct(case_data)
    dir_data = data_path(case_data)

    # Define the coefficients
    cuts = StorageValueCut[]
    for (id, val) ∈ enumerate(cuts_data)
        coeffs = [
            ElementValue(
                match_node(n, 𝒩),
                isa(v, Number) ? v : time_profile(v, 𝒯, dir_data),
            )
        for (n, v) ∈ val["coefficients"]]
        push!(cuts, StorageValueCut(id, coeffs, val["bound"]))
    end
    return cuts
end
function create_stor_val_cuts(
    cuts_data::Dict,
    𝒩::Vector{<:EMB.Node},
    case_data::AbstractCaseData,
)
    # Extract the time structure and the data path
    𝒯 = get_time_struct(case_data)
    dir_data = data_path(case_data)

    # Read the respective data frames for bounds and coefficients
    df_coeffs = CSV.read(
        joinpath(dir_data, normpath(cuts_data["coefficients"])),
        DataFrame;
        comment = "#",
    )
    df_bounds = CSV.read(
        joinpath(dir_data, normpath(cuts_data["bounds"])),
        DataFrame;
        comment = "#",
    )

    # Define the coefficients
    cuts = StorageValueCut[]
    for cut ∈ eachrow(df_bounds)
        coeffs = ElementValue[]
        for n ∈ eachrow(filter(r -> r.cut == cut.cut, df_coeffs))
            if isa(n.value, Number)
                value = n.value
            else
                # A column with a path is read as strings, including the numbers.
                num = tryparse(Float64, n.value)
                value = isnothing(num) ? time_profile(String(n.value), 𝒯, dir_data) : num
            end
            push!(coeffs, ElementValue(match_node(String(n.element), 𝒩), value))
        end
        push!(cuts, StorageValueCut(cut.cut, coeffs, cut.value))
    end
    return cuts
end
