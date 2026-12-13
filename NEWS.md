# Release notes

## Version 0.2.7 (2026-12-13)

### `EnergyModelsInputs` extension

* Added the extension `EMInpExt` for reading `RecHorOperationalModel`, `InitData`, `RecedingAccumulating`, and the future values from input files of `EnergyModelsInputs` (requires `EnergyModelsInputs` v0.9), moved from `EnergyModelsInputs`.
* `TransInitData` of transmission modes is read from the new key `TransInitialData` of `additional_data`, as `InitialData` creates an `InitData`.
* Future values receive the elements given by the field `element`, so that new future value types can use all elements registered in `ELEMENT_MAP` of `EnergyModelsInputs`.
* The functions `create_future_values` and `create_single_future_value` receive the vector of all element vectors instead of the nodes, and `create_stor_val_cuts` no longer receives the future value data.

## Version 0.2.6 (2026-11-19)

### Partitions in `ExtensionData` and `TransmissionMode`s

* The duration of the partitions of a `PartitionReset` is provided by the deepest object on the field path with a method for `period_duration`, *e.g.*, an `ExtensionData`, and the mapping of the partitions is stored per index object of the JuMP variables. All `PartitionProfile`s of an index object must result in the same partitions.
* `PartitionProfile`s in `TransmissionMode`s are mapped per `TransmissionMode` through a new method of `_index_path` in the `EnergyModelsGeography` extension.

### Tests

* Reduced the number of test types and declared the shared ones in `test/utils.jl`, so that the tests do not depend on the order of the test files.

## Version 0.2.5 (2026-11-05)

### Bugfix

* Fixed the extraction of results of variables with an integer index set, *e.g.*, `discharge_segment` of *[`HydroUnit` nodes](https://energymodelsx.github.io/EnergyModelsRenewableProducers.jl/stable/nodes/det_hydropower/generator/#nodes-det_hydro_power-generator-math-add)* in `EnergyModelsRenewableProducers`, through methods of `original` and `updated` for `Integer`s.

### Tests

* The examples are run in a separate process using only the environment of the `examples` folder, so that a missing dependency of an example fails the tests and the active environment of the test session is not changed.

## Version 0.2.4 (2026-10-06)

### Bugfix: Mapping of period partitions

* Fixed a bug for saving results of variables indexed over period partitions:
  * Added a mapping between the `PeriodPartition`s of the receding horizon problem and the original problem to the `UpdateCase`.
  * Variables indexed over period partitions are now extracted for the partitions within the implementation horizon and indexed by the partitions of the original problem.

## Version 0.2.3 (2026-09-29)

### Included support for `PartitionProfile`

* Support for `PartitionProfile` required significant structural rework.
* It requires the user to create a new method to an existing function to extract the durations of the individual partitions.

### Improved results saving

* Moved from `Array{Tuple}` to `DataFrame` in results mapping.
* Moved the mapping of `EMRH` `caseᵣₕ` to the orginal `case` from `filter` to a mapping dictionary to reduce the computational cost.
* Extract only the results for the periods that are saved.
* Extract only results for variables that are not indexed over strategic periods.

## Version 0.2.2 (2026-06-24)

### Bugfix

* Fixed undefined variable `𝒽` in POIExt/model.jl and used `𝒽₀` instead.
* Fixed undefined variable `op_per_strat` in POIExt/model.jl.

## Version 0.2.1 (2026-06-21)

* Restructured internal function structure:
  * Aim to reduce similar code in normal and `ParametricOptInterface` implementation.
  * Simplify code structure for potential changes in the future.
* Added keyword arguments for providing additional utilities:
  * Added possibility for scaling of the parameters indexed over strategic periods.
  * Added possibility to adjust solver parameters.

## Version 0.2.0 (2026-04-15)

* Adjusted to [`EnergyModelsBase` v0.10.0](https://github.com/EnergyModelsX/EnergyModelsBase.jl/releases/tag/v0.10.0):
  * Model worked without adjustments.
  * Test set was adjusted as implemented nodes did not adhere to definition of nodes.
* Breaking change still included to maintain the possibility to do bug fixes in version 0.1.x for existing models with `EnergyModelsBase` v0.9.x.

## Version 0.1.2 (2026-03-04)

### Bugfix

* Fixed a bug when the `FutureValue` vector was of type `Vector{FutureValue}`.

## Version 0.1.1 (2025-04-25)

* Introduction of `TypeFutureValue` for assigning a value to a variable for all instances of a given nodal type.

## Version 0.1.0 (2025-03-27)

Initial version of the package:

* Includes a receding horizon framework which can be based on two different types of horizons, based on the number of periods and based on the duration of the periods.
* Implemented for `EnergyModelsBase` and `EnergyModelsGeography`.
* Allows for future value description through a new `AbstractElement`.
* Utilizes `Accessors` for faster parameter updating.
* Supports `ParametricOptInterface` through an extension.
