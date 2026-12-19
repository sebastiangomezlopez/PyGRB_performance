import h5py
import numpy as np
from pycbc.tmpltbank.bank_output_utils import output_bank_to_file

hdf_bank = "/home/sebastian-gomezlopez/repositories/PyGRB_performance/files/multi_insp-common/banks/T_1.hdf"
xml_bank = "T_1.xml"  # or .xml

with h5py.File(hdf_bank, "r") as f:
    m1 = f["mass1"][:]
    m2 = f["mass2"][:]
    s1z = f["spin1z"][:] if "spin1z" in f else np.zeros_like(m1)
    s2z = f["spin2z"][:] if "spin2z" in f else np.zeros_like(m1)

# Each entry must be [mass1, mass2, spin1z, spin2z]
temp_bank = np.column_stack([m1, m2, s1z, s2z])

output_bank_to_file(
    xml_bank,
    temp_bank,
    program_name="hdf2xml",
    opt_dict={},
)

