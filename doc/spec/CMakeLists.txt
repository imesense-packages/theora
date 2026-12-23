set(_spec_src "${CMAKE_CURRENT_SOURCE_DIR}")
set(_spec_bin "${CMAKE_CURRENT_BINARY_DIR}")

# kpathsea uses ':' as the path separator on Unix and ';' on Windows.
if(WIN32)
    set(_spec_pathsep ";")
else()
    set(_spec_pathsep ":")
endif()

set(_spec_figures
    pic-frame
    hilbert-mb
    hilbert-block
    xifish
    superblock
    macroblock
    raster-block
    reference-frames
    pixel444
    pixel422
    pixel420
    idct
    fdct
    pic_even
    pic_even_odd
    pic_odd
    pic_odd_even
    lflim
)

# vp3huff generates vp3huff.tex on stdout.
add_executable(vp3huff "${_spec_src}/vp3huff.c")
set(_spec_vp3huff_tex "${_spec_bin}/vp3huff.tex")
add_custom_command(
    OUTPUT "${_spec_vp3huff_tex}"
    COMMAND "${CMAKE_COMMAND}"
        "-DEXECUTABLE=$<TARGET_FILE:vp3huff>"
        "-DOUTPUT_FILE=${_spec_vp3huff_tex}"
        -P "${PROJECT_SOURCE_DIR}/cmake/RunToFile.cmake"
    DEPENDS vp3huff "${PROJECT_SOURCE_DIR}/cmake/RunToFile.cmake"
    VERBATIM
)

# Convert xfig figures to PDF.
set(_spec_figure_pdfs "")
foreach(_fig IN LISTS _spec_figures)
    set(_fig_pdf "${_spec_bin}/${_fig}.pdf")
    add_custom_command(
        OUTPUT "${_fig_pdf}"
        COMMAND "${FIG2DEV_EXECUTABLE}" -L pdf -p 0 "${_spec_src}/${_fig}.fig" "${_fig_pdf}"
        DEPENDS "${_spec_src}/${_fig}.fig"
        VERBATIM
    )
    list(APPEND _spec_figure_pdfs "${_fig_pdf}")
endforeach()

set(_spec_pdf "${_spec_bin}/Theora.pdf")
add_custom_command(
    OUTPUT "${_spec_pdf}"
    COMMAND "${CMAKE_COMMAND}" -E rm -f spec.aux
    COMMAND "${CMAKE_COMMAND}" -E env
        "TEXINPUTS=.${_spec_pathsep}${_spec_bin}${_spec_pathsep}${_spec_src}${_spec_pathsep}"
        "${PDFLATEX_EXECUTABLE}" -interaction nonstopmode
        -output-directory "${_spec_bin}" "${_spec_src}/spec.tex"
    COMMAND "${CMAKE_COMMAND}" -E env
        "BIBINPUTS=${_spec_src}${_spec_pathsep}.${_spec_pathsep}"
        "BSTINPUT=${_spec_src}${_spec_pathsep}.${_spec_pathsep}"
        "${BIBTEX_EXECUTABLE}" spec.aux
    COMMAND "${CMAKE_COMMAND}" -E env
        "TEXINPUTS=.${_spec_pathsep}${_spec_bin}${_spec_pathsep}${_spec_src}${_spec_pathsep}"
        "${PDFLATEX_EXECUTABLE}" -interaction nonstopmode
        -output-directory "${_spec_bin}" "${_spec_src}/spec.tex"
    COMMAND "${CMAKE_COMMAND}" -E env
        "TEXINPUTS=.${_spec_pathsep}${_spec_bin}${_spec_pathsep}${_spec_src}${_spec_pathsep}"
        "${PDFLATEX_EXECUTABLE}" -interaction nonstopmode
        -output-directory "${_spec_bin}" "${_spec_src}/spec.tex"
    COMMAND "${CMAKE_COMMAND}" -E copy "${_spec_bin}/spec.pdf" "${_spec_pdf}"
    WORKING_DIRECTORY "${_spec_bin}"
    DEPENDS
        "${_spec_src}/spec.tex"
        "${_spec_src}/spec.bib"
        "${_spec_src}/ltablex.sty"
        "${_spec_vp3huff_tex}"
        ${_spec_figure_pdfs}
    VERBATIM
)

add_custom_target(theora_spec ALL DEPENDS "${_spec_pdf}")
