module wrapper_dmi
  import cv32e40p_apu_core_pkg::*;
#(
    parameter logic COREV_PULP = 0,
    parameter logic COREV_CLUSTER = 0,
    parameter logic FPU = 1,
    parameter logic FPU_ADDMUL_LAT = 0,
    parameter logic FPU_OTHERS_LAT = 0,
    parameter logic ZFINX = 1,
    parameter int unsigned NUM_MHPMCOUNTERS = 1
)(
    input  logic         clk,
    input  logic         rst_l,
    input  logic         scan_mode,
    input  logic         mbist_mode,

    input  logic [31:1]  rst_vec,
    input  logic         nmi_int,
    input  logic [31:1]  nmi_vec,

    input  logic         i_cpu_halt_req,
    input  logic         i_cpu_run_req,
    output logic         o_cpu_halt_ack,
    output logic         o_cpu_halt_status,
    output logic         o_debug_mode_status,
    output logic         o_cpu_run_ack,

    output logic         debug_brkpt_status,

    output logic         ifu_axi_arvalid,
    input  logic         ifu_axi_arready,
    output logic [31:0]  ifu_axi_araddr,
    input  logic         ifu_axi_rvalid,
    output logic         ifu_axi_rready,
    input  logic [31:0]  ifu_axi_rdata,

    output logic         lsu_axi_arvalid,
    input  logic         lsu_axi_arready,
    output logic [31:0]  lsu_axi_araddr,
    input  logic         lsu_axi_rvalid,
    output logic         lsu_axi_rready,
    input  logic [31:0]  lsu_axi_rdata,

    output logic         lsu_axi_awvalid,
    input  logic         lsu_axi_awready,
    output logic [31:0]  lsu_axi_awaddr,
    output logic [3:0]   lsu_axi_wstrb,
    output logic [31:0]  lsu_axi_wdata,
    output logic         lsu_axi_wvalid,
    input  logic         lsu_axi_wready,
    input  logic         lsu_axi_bvalid,
    output logic         lsu_axi_bready
);

  // Core memory wires
  logic instr_req, instr_gnt, instr_rvalid;
  logic [31:0] instr_addr, instr_rdata;

  logic data_req, data_gnt, data_rvalid;
  logic data_we;
  logic [3:0] data_be;
  logic [31:0] data_addr, data_wdata, data_rdata;

  // Instantiate CV32E40P top module
  cv32e40p_top #(
    .COREV_PULP(COREV_PULP),
    .COREV_CLUSTER(COREV_CLUSTER),
    .FPU(FPU),
    .FPU_ADDMUL_LAT(FPU_ADDMUL_LAT),
    .FPU_OTHERS_LAT(FPU_OTHERS_LAT),
    .ZFINX(ZFINX),
    .NUM_MHPMCOUNTERS(NUM_MHPMCOUNTERS)
  ) u_core (
    .clk_i(clk),
    .rst_ni(rst_l),
    .pulp_clock_en_i(1'b1),
    .scan_cg_en_i(scan_mode),

    .boot_addr_i({rst_vec, 1'b0}),
    .mtvec_addr_i({nmi_vec, 1'b0}),
    .dm_halt_addr_i(32'h1A110800),
    .hart_id_i(32'h0),
    .dm_exception_addr_i(32'h1A110808),

    .instr_req_o(instr_req),
    .instr_gnt_i(instr_gnt),
    .instr_rvalid_i(instr_rvalid),
    .instr_addr_o(instr_addr),
    .instr_rdata_i(instr_rdata),

    .data_req_o(data_req),
    .data_gnt_i(data_gnt),
    .data_rvalid_i(data_rvalid),
    .data_we_o(data_we),
    .data_be_o(data_be),
    .data_addr_o(data_addr),
    .data_wdata_o(data_wdata),
    .data_rdata_i(data_rdata),

    .irq_i(32'h0),
    .irq_ack_o(),
    .irq_id_o(),

    .debug_req_i(i_cpu_halt_req),
    .debug_havereset_o(debug_brkpt_status),
    .debug_running_o(o_cpu_run_ack),
    .debug_halted_o(o_cpu_halt_status),

    .fetch_enable_i(i_cpu_run_req),
    .core_sleep_o()
  );

  assign o_cpu_halt_ack = o_cpu_halt_status;
  assign o_debug_mode_status = o_cpu_halt_status;

  // Instruction AXI bridge
  mem_to_axi4lite_bridge instr_axi_bridge (
    .clk(clk),
    .rst_n(rst_l),
    .req_i(instr_req),
    .gnt_o(instr_gnt),
    .we_i(1'b0),
    .addr_i(instr_addr),
    .wdata_i(32'h0),
    .be_i(4'b1111),
    .rvalid_o(instr_rvalid),
    .rdata_o(instr_rdata),
    .axi_awvalid(),
    .axi_awready(1'b0),
    .axi_awaddr(),
    .axi_wvalid(),
    .axi_wready(1'b0),
    .axi_wdata(),
    .axi_wstrb(),
    .axi_bvalid(1'b0),
    .axi_bready(),
    .axi_arvalid(ifu_axi_arvalid),
    .axi_arready(ifu_axi_arready),
    .axi_araddr(ifu_axi_araddr),
    .axi_rvalid(ifu_axi_rvalid),
    .axi_rready(ifu_axi_rready),
    .axi_rdata(ifu_axi_rdata)
  );

  // Data AXI bridge
  mem_to_axi4lite_bridge data_axi_bridge (
    .clk(clk),
    .rst_n(rst_l),
    .req_i(data_req),
    .gnt_o(data_gnt),
    .we_i(data_we),
    .addr_i(data_addr),
    .wdata_i(data_wdata),
    .be_i(data_be),
    .rvalid_o(data_rvalid),
    .rdata_o(data_rdata),
    .axi_awvalid(lsu_axi_awvalid),
    .axi_awready(lsu_axi_awready),
    .axi_awaddr(lsu_axi_awaddr),
    .axi_wvalid(lsu_axi_wvalid),
    .axi_wready(lsu_axi_wready),
    .axi_wdata(lsu_axi_wdata),
    .axi_wstrb(lsu_axi_wstrb),
    .axi_bvalid(lsu_axi_bvalid),
    .axi_bready(lsu_axi_bready),
    .axi_arvalid(lsu_axi_arvalid),
    .axi_arready(lsu_axi_arready),
    .axi_araddr(lsu_axi_araddr),
    .axi_rvalid(lsu_axi_rvalid),
    .axi_rready(lsu_axi_rready),
    .axi_rdata(lsu_axi_rdata)
  );

endmodule
