@echo off
setlocal
if not exist build\sim mkdir build\sim
pushd build\sim || exit /b 1
call xvlog -sv ../../rtl/checksum.sv ../../rtl/checksum_tree.sv ../../rtl/fast_test.sv ../../rtl/basys3.sv ../../tb/checksum_tb.sv
if errorlevel 1 goto fail
call xelab checksum_tb -s regression
if errorlevel 1 goto fail
call xsim regression -runall -log regression.log
if errorlevel 1 goto fail
findstr /B "PASS " regression.log || goto fail
popd
exit /b 0
:fail
popd
exit /b 1
