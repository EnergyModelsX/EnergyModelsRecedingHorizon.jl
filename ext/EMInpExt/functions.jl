function EMInp.create_modeltype(
    type::Type{RecHorOperationalModel},
    dir_data::String,
    data::Dict,
    𝒫::Vector{<:Resource},
    𝒯::TimeStructure,
    storyline::AbstractStoryline,
)
    # Create the modeltype from the global data
    co2_name = get(data, "co2_instance", "CO2")
    return RecHorOperationalModel(
        resource_dict(Dict(data["emission_limit"]), 𝒫, 𝒯, dir_data),
        resource_dict(Dict(data["emission_price"]), 𝒫, 𝒯, dir_data),
        match_resource(co2_name, 𝒫),
    )
end

EMInp.create_element_desc(
    desc_type::Type{FutureValueDesc},
    data::Dict,
    casetype::EMInp.AbstractInputCase,
    storyline::AbstractStoryline,
) = FutureValueDesc(copy(data["future_values"]))

function EMInp.create_elements(
    desc::FutureValueDesc,
    𝒳ᵛᵉᶜ::Vector{Vector},
    casedata::AbstractCaseData,
    modeltype::EnergyModel,
)
    𝒱, 𝒱_𝒳 = create_future_values(𝒳ᵛᵉᶜ, casedata, desc, modeltype)
    return Vector[𝒱], 𝒱_𝒳
end

function EMInp.create_input_files(
    case::Case,
    modeltype::RecHorOperationalModel,
    folder::String;
    kwargs...,
)
    throw(
        ArgumentError(
            "Writing input files is not implemented for the model type " *
            "`RecHorOperationalModel`.",
        ),
    )
end
