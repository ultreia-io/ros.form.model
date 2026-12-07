#' Supported ROS fishing gears and form versions
#'
#' Use these lists to see what [load_ros_form_model()] accepts.
#'
#' - `ROS_AVAILABLE_GEARS` lists the supported fishing gears.
#' - `ROS_AVAILABLE_FORM_VERSIONS` lists the supported ROS form model versions.
#'
#' To load a model, choose one value from each list. Use `ROS_GEAR_LL` for
#' longline or `ROS_GEAR_PS` for purse seine, and a version constant such as
#' `ROS_FORM_VERSION_4_2_0`. Supply both values explicitly.
#'
#' @format Character constants.
#' @examples
#' # List the available fishing gears and form versions.
#' ROS_AVAILABLE_GEARS
#' ROS_AVAILABLE_FORM_VERSIONS
#' # Load the longline 4.2.0 form model.
#' load_ros_form_model(gear = ROS_GEAR_LL, form_version = ROS_FORM_VERSION_4_2_0)
#' @name ros_form_constants
NULL

#' @rdname ros_form_constants
#' @export
ROS_GEAR_LL <- "ll"

#' @rdname ros_form_constants
#' @export
ROS_GEAR_PS <- "ps"

#' @rdname ros_form_constants
#' @export
ROS_AVAILABLE_GEARS <- c(ROS_GEAR_LL, ROS_GEAR_PS)

#' @rdname ros_form_constants
#' @export
ROS_FORM_VERSION_3_3_0 <- "3.3.0"

#' @rdname ros_form_constants
#' @export
ROS_FORM_VERSION_4_0_0 <- "4.0.0"

#' @rdname ros_form_constants
#' @export
ROS_FORM_VERSION_4_1_0 <- "4.1.0"

#' @rdname ros_form_constants
#' @export
ROS_FORM_VERSION_4_2_0 <- "4.2.0"

#' @rdname ros_form_constants
#' @export
ROS_AVAILABLE_FORM_VERSIONS <- c(
  ROS_FORM_VERSION_3_3_0,
  ROS_FORM_VERSION_4_0_0,
  ROS_FORM_VERSION_4_1_0,
  ROS_FORM_VERSION_4_2_0
)
