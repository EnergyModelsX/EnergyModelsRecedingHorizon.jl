# Test that the types of `EnergyModelsRecedingHorizon` are read from input files
@testset "Input processing" begin
    # Read the receding horizon case from the input files in the folder `data`
    dir = joinpath(@__DIR__, "data")
    𝒯 = TwoLevel(1, 4, SimpleTimes(4, 1))
    case, modeltype = setup_case(dir, RecHorOperationalModel, 𝒯, BaseCase("case_rh"))
    casedata, _ = EMInp.create_casedata(
        dir,
        RecHorOperationalModel,
        𝒯,
        BaseStoryline(),
        BaseCase("case_rh"),
    )
    𝒫 = get_products(case)
    𝒩 = get_nodes(case)
    𝒱 = get_future_value(case)
    𝒳ᵛᵉᶜ = get_elements_vec(case)
    stor = EMInp.match_node("storage", 𝒩)
    optimizer = optimizer_with_attributes(HiGHS.Optimizer, MOI.Silent() => true)

    @testset "Reading" begin
        # Test that the model type is created from the global data
        # - EMInp.create_modeltype(type::Type{RecHorOperationalModel}, dir_data::String, data::Dict, 𝒫::Vector{<:Resource}, 𝒯::TimeStructure, storyline::AbstractStoryline)
        @testset "Model type" begin
            co2 = EMInp.match_resource("CO₂", 𝒫)
            @test isa(modeltype, RecHorOperationalModel)
            @test emission_limit(modeltype) == Dict(co2 => FixedProfile(100))
            @test emission_price(modeltype) == Dict(co2 => FixedProfile(0))
            @test co2_instance(modeltype) == co2

            # Test that the CO₂ instance is `CO2` without the key `co2_instance`
            co2_def = ResourceEmit("CO2", 1.0)
            data = Dict(
                "emission_limit" => Dict("CO2" => 100),
                "emission_price" => Dict("CO2" => 0),
            )
            modeltype_def = EMInp.create_modeltype(
                RecHorOperationalModel,
                "",
                data,
                [co2_def],
                𝒯,
                BaseStoryline(),
            )
            @test co2_instance(modeltype_def) == co2_def
        end

        # Test that the storage receives the storage behavior and the initial data
        # - EMInp.create_single_data(data_type::Type{InitData}, element_type, element_data::Dict, case_data::AbstractCaseData, modeltype::RecHorOperationalModel)
        @testset "Initial data" begin
            @test isa(stor, RefStorage{RecedingAccumulating})
            @test isa(data_init(stor), InitData)
            @test data_init(stor).init_val_dict == Dict(:stor_level => 20)

            # Test that the initial data is ignored with a warning in other models
            # - EMInp.create_single_data(data_type::Type{InitData}, element_type, element_data::Dict, case_data::AbstractCaseData, modeltype::EnergyModel)
            msg =
                "The extension data `InitialData` is only used with a " *
                "`RecHorOperationalModel`. It is ignored for the model type " *
                "`OperationalModel`."
            case_op, _ = @test_logs (:warn, msg) setup_case(
                dir,
                OperationalModel,
                𝒯,
                BaseCase("case_rh"),
            )
            stor_op = EMInp.match_node("storage", get_nodes(case_op))
            @test !any(isa(data, InitData) for data ∈ node_data(stor_op))
        end

        # Test that the `TypeFutureValue` is created with the coupling to the nodes
        # - EMInpExt.create_single_future_value(fv_type::Type{TypeFutureValue}, id, fv_data::Dict, 𝒳ᵛᵉᶜ::Vector{Vector}, case_data::AbstractCaseData, storyline::AbstractStoryline, modeltype::EnergyModel)
        @testset "TypeFutureValue" begin
            v = only(filter(v -> isa(v, TypeFutureValue), 𝒱))
            @test EMRH.element_type(v) == RefSource
            @test EMRH.coefficients(v) == Dict(:cap_use => -2)
            @test [get_future_value, get_nodes] ∈ get_couplings(case)
        end

        @testset "StorageValueCuts" begin
            𝒱ˢ = filter(v -> isa(v, StorageValueCuts), 𝒱)
            @test length(𝒱ˢ) == 2
            @test [get_future_value] ∈ get_couplings(case)

            # Test that the cuts are created from a vector, without time weight
            # - EMInpExt.create_single_future_value(fv_type::Type{StorageValueCuts}, id, fv_data::Dict, 𝒳ᵛᵉᶜ::Vector{Vector}, case_data::AbstractCaseData, storyline::AbstractStoryline, modeltype::EnergyModel)
            # - EMInpExt.create_stor_val_cuts(cuts_data::Vector, 𝒩::Vector{<:EMB.Node}, case_data::AbstractCaseData)
            v = only(filter(v -> v.id == "time_0", 𝒱ˢ))
            @test EMRH.cuts_time(v) == 0
            @test EMRH.weight(v) == 1
            @test EMRH.time_weight(v) == 1
            @test EMRH.cut_rhs.(EMRH.cuts(v)) == [0, 250]
            @test EMRH.coefficients.(EMRH.cuts(v)) == [[(stor, -50)], [(stor, -40)]]

            # Test that the cuts are created from CSV files
            # - EMInpExt.create_stor_val_cuts(cuts_data::Dict, 𝒩::Vector{<:EMB.Node}, case_data::AbstractCaseData)
            v = only(filter(v -> v.id == "time_4", 𝒱ˢ))
            @test EMRH.cuts_time(v) == 4
            @test EMRH.weight(v) == 1
            @test EMRH.time_weight(v) == 0.5
            @test EMRH.cut_rhs.(EMRH.cuts(v)) == [0, 500]
            @test EMRH.coefficients.(EMRH.cuts(v)) == [[(stor, -60)], [(stor, -30)]]

            # Test that a coefficient can be a path to a CSV file of a profile
            # - EMInpExt.create_stor_val_cuts(cuts_data::Vector, 𝒩::Vector{<:EMB.Node}, case_data::AbstractCaseData)
            # - EMInpExt.create_stor_val_cuts(cuts_data::Dict, 𝒩::Vector{<:EMB.Node}, case_data::AbstractCaseData)
            vals = [100, 90, 80, 70]
            coeffs = Dict("storage" => "Default/cut_profile.csv")
            cuts_data = [Dict("coefficients" => coeffs, "bound" => 0)]
            cuts = EMInpExt.create_stor_val_cuts(cuts_data, 𝒩, casedata)
            n, val = only(EMRH.coefficients(only(cuts)))
            @test n == stor
            @test isa(val, OperationalProfile)
            @test [val[t] for t ∈ 𝒯] == vals
            cuts_data = Dict(
                "coefficients" => "Default/cut_profile_coeffs.csv",
                "bounds" => "Default/cut_profile_bounds.csv",
            )
            cuts = EMInpExt.create_stor_val_cuts(cuts_data, 𝒩, casedata)
            n, val = only(EMRH.coefficients(only(cuts)))
            @test n == stor
            @test [val[t] for t ∈ 𝒯] == vals
        end

        # Test that the future values receive the elements given by the key `element`
        # - EMInpExt.create_future_values(𝒳ᵛᵉᶜ::Vector{Vector}, casedata::AbstractCaseData, casedesc::Union{EMInp.AbstractCaseDesc,AbstractElementDesc}, modeltype::EnergyModel)
        # - EMInpExt.create_single_future_value(fv_type::Type{TypeFutureValue}, id, fv_data::Dict, 𝒳ᵛᵉᶜ::Vector{Vector}, case_data::AbstractCaseData, storyline::AbstractStoryline, modeltype::EnergyModel)
        @testset "Elements of future values" begin
            create_fv(fv_data) = EMInpExt.create_future_values(
                𝒳ᵛᵉᶜ,
                casedata,
                EMInpExt.FutureValueDesc(Dict("fv" => fv_data)),
                modeltype,
            )

            # Test that a `TypeFutureValue` uses the nodes without the key `element`
            fv_data = Dict(
                "type" => "TypeFutureValue",
                "element_type" => "RefSource",
                "future_value" => Dict("cap_use" => 1),
            )
            𝒱ᵗ, 𝒱ᵗ_𝒳 = create_fv(fv_data)
            @test EMRH.element_type(only(𝒱ᵗ)) == RefSource
            @test 𝒱ᵗ_𝒳 == [[get_future_value, get_nodes]]

            # Test that a `TypeFutureValue` uses the links with the key `element`
            fv_data = Dict(
                "type" => "TypeFutureValue",
                "element" => "Link",
                "element_type" => "Direct",
                "future_value" => Dict("cap_use" => 1),
            )
            𝒱ᵗ, 𝒱ᵗ_𝒳 = create_fv(fv_data)
            @test EMRH.element_type(only(𝒱ᵗ)) == Direct
            @test 𝒱ᵗ_𝒳 == [[get_future_value, get_links]]

            # Test the errors for unregistered type strings
            msg =
                "The type string `Nod` of the field `element` is used within a " *
                "declaration, but not registered. Please check that you do not have a " *
                "typo and that the package providing the type is loaded."
            fv_data = Dict("type" => "TypeFutureValue", "element" => "Nod")
            @test_throws ArgumentError(msg) create_fv(fv_data)
            msg =
                "The type string `RefSourc` of the field `element_type` is used within a " *
                "declaration, but not registered. Please check that you do not have a " *
                "typo and that the package providing the type is loaded."
            fv_data = Dict(
                "type" => "TypeFutureValue",
                "element_type" => "RefSourc",
                "future_value" => Dict("cap_use" => 1),
            )
            @test_throws ArgumentError(msg) create_fv(fv_data)
        end

        @testset "Element description" begin
            area_trans_desc = Base.get_extension(EMInp, :EMGExt).AreaTransDesc
            desc_types(desc) = typeof.(EMInp.get_element_desc(desc))

            # Test that the key `future_values` is read in both input cases after the others
            # - EMInp.element_order(::Type{FutureValueDesc})
            names_base = ["links", "techs", "future_values"]
            @test EMInp.element_names(BaseCase("case")) == names_base
            names_geo = ["areas", "transmissions", "future_values"]
            @test EMInp.element_names(GeoBaseCase("case")) == names_geo

            # Test that the future value description is created from the key `future_values`
            # - EMInp.create_element_desc(desc_type::Type{FutureValueDesc}, data::Dict, casetype::EMInp.AbstractInputCase, storyline::AbstractStoryline)
            data = Dict("techs" => Dict(), "future_values" => Dict("fv" => Dict()))
            desc = EMInp.create_casedesc(data, BaseCase("case"), BaseStoryline())
            @test desc_types(desc) == [EMInp.NodeLinkDesc, EMInpExt.FutureValueDesc]
            data = Dict(
                "areas" => Dict(),
                "transmissions" => Dict(),
                "future_values" => Dict(),
            )
            desc = EMInp.create_casedesc(data, GeoBaseCase("case"), BaseStoryline())
            @test desc_types(desc) == [area_trans_desc, EMInpExt.FutureValueDesc]

            # Test the future values of the descriptions and of the case data
            # - EMRH.get_future_value(case_desc::FutureValueDesc)
            # - EMRH.get_future_value(case_desc::EMInp.ElementCaseDesc)
            # - EMRH.get_future_value(casedata::AbstractCaseData)
            fv_desc = EMInpExt.FutureValueDesc(Dict("fv" => Dict()))
            @test get_future_value(fv_desc) == Dict("fv" => Dict())
            desc = EMInp.ElementCaseDesc(EMInp.AbstractElementDesc[fv_desc])
            @test get_future_value(desc) == Dict("fv" => Dict())
            @test get_future_value(EMInp.CaseData(casedata, desc)) == Dict("fv" => Dict())
            desc_empty = EMInp.ElementCaseDesc(EMInp.AbstractElementDesc[])
            @test get_future_value(desc_empty) == Dict()

            # Test that the future values are created after the nodes, also if their
            # description is placed first
            # - EMInp.requires(::Type{FutureValueDesc})
            # - EMInp.create_elements(desc::FutureValueDesc, 𝒳ᵛᵉᶜ::Vector{Vector}, casedata::AbstractCaseData, modeltype::EnergyModel)
            desc_rh = EMInp.case_desc(casedata)
            descs = EMInp.AbstractElementDesc[
                EMInp.get_element_desc(desc_rh, EMInpExt.FutureValueDesc),
                EMInp.get_element_desc(desc_rh, EMInp.NodeLinkDesc),
            ]
            casedata_fv = EMInp.CaseData(casedata, EMInp.ElementCaseDesc(descs))
            case_fv = EMInp.create_case(casedata_fv, modeltype)
            couplings = [
                [get_nodes, get_links],
                [get_future_value, get_nodes],
                [get_future_value],
            ]
            @test isa(get_elements_vec(case_fv)[3], Vector{<:FutureValue})
            @test length(get_future_value(case_fv)) == 3
            @test issetequal(get_couplings(case_fv), couplings)
        end

        # Test that a receding horizon case is read from input files
        @testset "Case" begin
            # Test the element vectors and the couplings
            @test isa(𝒳ᵛᵉᶜ[1], Vector{<:EMB.Node})
            @test isa(𝒳ᵛᵉᶜ[2], Vector{<:Link})
            @test isa(𝒳ᵛᵉᶜ[3], Vector{<:FutureValue})
            @test length(𝒱) == 3
            couplings = [
                [get_nodes, get_links],
                [get_future_value, get_nodes],
                [get_future_value],
            ]
            @test issetequal(get_couplings(case), couplings)

            # Test the objective value of the case
            m = run_model(case, modeltype, optimizer)
            @test termination_status(m) == MOI.OPTIMAL
            @test objective_value(m) ≈ 2280 atol = TEST_ATOL

            # Test that the case can be solved with the receding horizon framework
            case.misc[:horizons] = PeriodHorizons(4, 1, 2, 1)
            res = run_model_rh(case, modeltype, optimizer)
            @test all(res[:opt_status].y .== MOI.OPTIMAL)
        end

        # Test that a receding horizon case with areas is read from input files
        @testset "Areas" begin
            case_geo, modeltype_geo =
                setup_case(dir, RecHorOperationalModel, 𝒯, GeoBaseCase("case_geo"))
            𝒩ᵍ = get_nodes(case_geo)
            𝒜 = get_areas(case_geo)
            stor_geo = EMInp.match_node("area_b_storage", 𝒩ᵍ)

            # Test the element vectors, the couplings, and the storage
            𝒳ᵛᵉᶜᵍ = get_elements_vec(case_geo)
            @test length(𝒳ᵛᵉᶜᵍ) == 5
            @test isa(𝒳ᵛᵉᶜᵍ[1], Vector{<:EMB.Node})
            @test isa(𝒳ᵛᵉᶜᵍ[2], Vector{<:Link})
            @test isa(𝒳ᵛᵉᶜᵍ[3], Vector{<:EMG.Area})
            @test isa(𝒳ᵛᵉᶜᵍ[4], Vector{<:EMG.Transmission})
            @test isa(𝒳ᵛᵉᶜᵍ[5], Vector{<:FutureValue})
            couplings = [
                [get_nodes, get_links],
                [get_areas, get_transmissions],
                [get_future_value, get_nodes],
            ]
            @test issetequal(get_couplings(case_geo), couplings)
            @test EMRH.element_type(only(get_future_value(case_geo))) == RefSink
            @test isa(stor_geo, RefStorage{RecedingAccumulating})
            @test data_init(stor_geo).init_val_dict == Dict(:stor_level => 20)

            # Test that the transmission mode receives the transmission initial data
            # - EMInp.create_single_data(data_type::Type{TransInitData}, element_type, element_data::Dict, case_data::AbstractCaseData, modeltype::RecHorOperationalModel)
            ℳ = modes(get_transmissions(case_geo))
            tm = only(filter(mode -> isa(mode, PipeLinepackSimple), ℳ))
            @test isa(data_init(tm), TransInitData)
            @test data_init(tm).init_val_dict == Dict(:linepack_stor_level => 5)

            # Test that the transmission initial data is ignored with a warning in other
            # models
            # - EMInp.create_single_data(data_type::Type{TransInitData}, element_type, element_data::Dict, case_data::AbstractCaseData, modeltype::EnergyModel)
            msg =
                "The extension data `TransInitialData` is only used with a " *
                "`RecHorOperationalModel`. It is ignored for the model type " *
                "`OperationalModel`."
            case_op, _ = @test_logs (:warn, msg) match_mode = :any setup_case(
                dir,
                OperationalModel,
                𝒯,
                GeoBaseCase("case_geo"),
            )
            ℳᵒᵖ = modes(get_transmissions(case_op))
            tm_op = only(filter(mode -> isa(mode, PipeLinepackSimple), ℳᵒᵖ))
            @test !any(isa(data, TransInitData) for data ∈ EMG.mode_data(tm_op))

            # Test the objective value of the case
            m = run_model(case_geo, modeltype_geo, optimizer)
            @test termination_status(m) == MOI.OPTIMAL
            @test objective_value(m) ≈ 10 atol = TEST_ATOL

            # Test that a `TypeFutureValue` uses the areas with the key `element`
            # - EMInpExt.create_single_future_value(fv_type::Type{TypeFutureValue}, id, fv_data::Dict, 𝒳ᵛᵉᶜ::Vector{Vector}, case_data::AbstractCaseData, storyline::AbstractStoryline, modeltype::EnergyModel)
            casedata_geo, _ = EMInp.create_casedata(
                dir,
                RecHorOperationalModel,
                𝒯,
                BaseStoryline(),
                GeoBaseCase("case_geo"),
            )
            create_fv(fv_data) = EMInpExt.create_future_values(
                𝒳ᵛᵉᶜᵍ,
                casedata_geo,
                EMInpExt.FutureValueDesc(Dict("fv" => fv_data)),
                modeltype_geo,
            )
            fv_data = Dict(
                "type" => "TypeFutureValue",
                "element" => "Area",
                "element_type" => "RefArea",
                "future_value" => Dict("cap_use" => 1),
            )
            𝒱ᵗ, 𝒱ᵗ_𝒳 = create_fv(fv_data)
            @test EMRH.element_type(only(𝒱ᵗ)) == RefArea
            @test 𝒱ᵗ_𝒳 == [[get_future_value, get_areas]]
        end
    end

    # Test that writing input files throws an error for receding horizon models
    # - EMInp.create_input_files(case::Case, modeltype::RecHorOperationalModel, folder::String; kwargs...)
    @testset "Writing" begin
        msg =
            "Writing input files is not implemented for the model type " *
            "`RecHorOperationalModel`."
        @test_throws ArgumentError(msg) create_input_files(case, modeltype, mktempdir())
    end
end
