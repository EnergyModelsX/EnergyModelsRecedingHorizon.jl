function EMInp.create_single_data(
    data_type::Type{InitData},
    element_type,
    element_data::Dict,
    case_data::AbstractCaseData,
    modeltype::RecHorOperationalModel,
)
    return InitData(Dict(Symbol(k) => v for (k, v) ∈ element_data["initial_data_value"]))
end
function EMInp.create_single_data(
    data_type::Type{InitData},
    element_type,
    element_data::Dict,
    case_data::AbstractCaseData,
    modeltype::EnergyModel,
)
    @warn(
        "The extension data `InitialData` is only used with a `RecHorOperationalModel`. " *
        "It is ignored for the model type `$(nameof(typeof(modeltype)))`.",
        maxlog = 1,
    )
    return nothing
end
function EMInp.create_single_data(
    data_type::Type{TransInitData},
    element_type,
    element_data::Dict,
    case_data::AbstractCaseData,
    modeltype::RecHorOperationalModel,
)
    # The constructor of `TransInitData` is provided by the extension `EMGExt`.
    isnothing(Base.get_extension(EMRH, :EMGExt)) && throw(
        ArgumentError(
            "The extension data `TransInitialData` requires the package " *
            "`EnergyModelsGeography`. Please load `EnergyModelsGeography` before " *
            "reading the input files.",
        ),
    )
    init_dict = Dict(Symbol(k) => v for (k, v) ∈ element_data["initial_data_value"])
    return TransInitData(init_dict)
end
function EMInp.create_single_data(
    data_type::Type{TransInitData},
    element_type,
    element_data::Dict,
    case_data::AbstractCaseData,
    modeltype::EnergyModel,
)
    @warn(
        "The extension data `TransInitialData` is only used with a " *
        "`RecHorOperationalModel`. It is ignored for the model type " *
        "`$(nameof(typeof(modeltype)))`.",
        maxlog = 1,
    )
    return nothing
end
