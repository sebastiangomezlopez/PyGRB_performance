import argparse
import h5py
import numpy as np
from pycbc.tmpltbank.bank_output_utils import output_bank_to_file


def main():
    parser = argparse.ArgumentParser(
        description="Convert an HDF template bank file to an XML template bank file."
    )
    parser.add_argument(
        "--input-file",
        required=True,
        help="Path to the input HDF template bank file.",
    )
    parser.add_argument(
        "--output-file",
        required=True,
        help="Path to the output XML template bank file.",
    )
    args = parser.parse_args()

    with h5py.File(args.input_file, "r") as f:
        m1 = f["mass1"][:]
        m2 = f["mass2"][:]
        s1z = f["spin1z"][:] if "spin1z" in f else np.zeros_like(m1)
        s2z = f["spin2z"][:] if "spin2z" in f else np.zeros_like(m1)

    # Each entry must be [mass1, mass2, spin1z, spin2z]
    temp_bank = np.column_stack([m1, m2, s1z, s2z])

    output_bank_to_file(
        args.output_file,
        temp_bank,
        program_name="hdf2xml",
        opt_dict={},
    )


if __name__ == "__main__":
    main()
