!-----------------------------------------------------------------------
!   Copyright 2026 OpenAI
!
!   Compatibility wrapper for METIS 5 on current Linux systems.
!-----------------------------------------------------------------------
module metisCompatMod
    use, intrinsic :: iso_c_binding, only: c_int, c_null_ptr, c_ptr
    use errorMessage

    implicit none

    integer, parameter :: METIS_NOPTIONS_F = 40
    integer, parameter :: METIS_OPTION_NUMBERING_F = 18
    integer(c_int), parameter :: METIS_OK = 1_c_int

    interface
        integer(c_int) function METIS_SetDefaultOptions(options) bind(C, name="METIS_SetDefaultOptions")
            import :: c_int
            integer(c_int) :: options(*)
        end function METIS_SetDefaultOptions

        integer(c_int) function METIS_PartGraphRecursive(nvtxs, ncon, xadj, adjncy, vwgt, vsize, adjwgt, nparts, tpwgts, ubvec, options, edgecut, part) bind(C, name="METIS_PartGraphRecursive")
            import :: c_int, c_ptr
            integer(c_int) :: nvtxs
            integer(c_int) :: ncon
            integer(c_int) :: xadj(*)
            integer(c_int) :: adjncy(*)
            type(c_ptr), value :: vwgt
            type(c_ptr), value :: vsize
            type(c_ptr), value :: adjwgt
            integer(c_int) :: nparts
            type(c_ptr), value :: tpwgts
            type(c_ptr), value :: ubvec
            integer(c_int) :: options(*)
            integer(c_int) :: edgecut
            integer(c_int) :: part(*)
        end function METIS_PartGraphRecursive
    end interface

contains

    subroutine partitionGraphRecursive(nelem, xadj, adjncy, nparts, part, errmsg)
        implicit none

        integer, intent(in) :: nelem
        integer, intent(in) :: nparts
        integer, dimension(:), intent(in) :: xadj
        integer, dimension(:), intent(in) :: adjncy
        integer, dimension(:), intent(out) :: part
        type(error_message) :: errmsg

        character(len=22) :: myname
        character(len=256) :: message
        integer :: last_adjncy
        integer(c_int) :: c_nelem, c_ncon, c_nparts
        integer(c_int) :: c_edgecut, c_status
        integer(c_int), dimension(:), allocatable :: c_xadj
        integer(c_int), dimension(:), allocatable :: c_adjncy
        integer(c_int), dimension(:), allocatable :: c_part
        integer(c_int), dimension(:), allocatable :: c_options

        myname = "metisCompatMod"

        if (size(xadj) /= nelem + 1) then
            call add(errmsg, 2, "Invalid METIS xadj size.", myname)
            return
        end if
        if (size(part) /= nelem) then
            call add(errmsg, 2, "Invalid METIS partition vector size.", myname)
            return
        end if
        if (xadj(1) /= 1) then
            call add(errmsg, 2, "METIS input uses unsupported numbering.", myname)
            return
        end if

        last_adjncy = xadj(nelem + 1) - 1
        if (last_adjncy < 0 .or. last_adjncy > size(adjncy)) then
            call add(errmsg, 2, "Invalid METIS adjacency bounds.", myname)
            return
        end if

        allocate(c_xadj(size(xadj)))
        allocate(c_adjncy(last_adjncy))
        allocate(c_part(nelem))
        allocate(c_options(METIS_NOPTIONS_F))

        c_xadj = int(xadj, c_int)
        if (last_adjncy > 0) c_adjncy = int(adjncy(1:last_adjncy), c_int)
        c_nelem = int(nelem, c_int)
        c_ncon = 1_c_int
        c_nparts = int(nparts, c_int)

        c_status = METIS_SetDefaultOptions(c_options)
        if (c_status /= METIS_OK) then
            write(message, '(a, i0, a)') "METIS_SetDefaultOptions failed with status ", c_status, "."
            call add(errmsg, 2, trim(message), myname)
            return
        end if

        c_options(METIS_OPTION_NUMBERING_F) = 1_c_int

        c_status = METIS_PartGraphRecursive(c_nelem, c_ncon, c_xadj, c_adjncy, c_null_ptr, c_null_ptr, c_null_ptr, c_nparts, c_null_ptr, c_null_ptr, c_options, c_edgecut, c_part)
        if (c_status /= METIS_OK) then
            write(message, '(a, i0, a)') "METIS_PartGraphRecursive failed with status ", c_status, "."
            call add(errmsg, 2, trim(message), myname)
            return
        end if

        part = int(c_part)
        if (any(part < 1) .or. any(part > nparts)) then
            call add(errmsg, 2, "METIS returned an invalid partition numbering.", myname)
        end if
    end subroutine partitionGraphRecursive

end module metisCompatMod
