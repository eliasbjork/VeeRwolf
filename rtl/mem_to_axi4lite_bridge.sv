module mem_to_axi4lite_bridge #(
    parameter int unsigned ADDR_WIDTH = 32,
    parameter int unsigned DATA_WIDTH = 32
) (
    input  logic              clk,
    input  logic              rst_n,

    // Core memory interface
    input  logic              req_i,
    output logic              gnt_o,
    input  logic              we_i,
    input  logic [ADDR_WIDTH-1:0] addr_i,
    input  logic [DATA_WIDTH-1:0] wdata_i,
    input  logic [3:0]        be_i,
    output logic              rvalid_o,
    output logic [DATA_WIDTH-1:0] rdata_o,

    // AXI4-Lite Master Interface
    output logic                  axi_awvalid,
    input  logic                  axi_awready,
    output logic [ADDR_WIDTH-1:0] axi_awaddr,

    output logic                  axi_wvalid,
    input  logic                  axi_wready,
    output logic [DATA_WIDTH-1:0] axi_wdata,
    output logic [3:0]            axi_wstrb,

    input  logic                  axi_bvalid,
    output logic                  axi_bready,

    output logic                  axi_arvalid,
    input  logic                  axi_arready,
    output logic [ADDR_WIDTH-1:0] axi_araddr,

    input  logic                  axi_rvalid,
    output logic                  axi_rready,
    input  logic [DATA_WIDTH-1:0] axi_rdata
);

    typedef enum logic [2:0] {
        IDLE,
        WRITE_ADDR,
        WRITE_DATA,
        WRITE_RESP,
        READ_ADDR,
        READ_DATA
    } state_e;

    state_e state, next_state;

    logic [ADDR_WIDTH-1:0] addr_q;
    logic [DATA_WIDTH-1:0] wdata_q;
    logic [3:0]            be_q;
    logic                  we_q;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
        end else begin
            state <= next_state;
        end
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            addr_q  <= '0;
            wdata_q <= '0;
            be_q    <= '0;
            we_q    <= 1'b0;
        end else if (state == IDLE && req_i) begin
            addr_q  <= addr_i;
            wdata_q <= wdata_i;
            be_q    <= be_i;
            we_q    <= we_i;
        end
    end

    always_comb begin
        next_state = state;
        unique case (state)
            IDLE:       if (req_i) next_state = we_i ? WRITE_ADDR : READ_ADDR;
            WRITE_ADDR: if (axi_awready) next_state = WRITE_DATA;
            WRITE_DATA: if (axi_wready)  next_state = WRITE_RESP;
            WRITE_RESP: if (axi_bvalid)  next_state = IDLE;
            READ_ADDR:  if (axi_arready) next_state = READ_DATA;
            READ_DATA:  if (axi_rvalid)  next_state = IDLE;
        endcase
    end

    assign axi_awvalid = (state == WRITE_ADDR);
    assign axi_awaddr  = addr_q;

    assign axi_wvalid  = (state == WRITE_DATA);
    assign axi_wdata   = wdata_q;
    assign axi_wstrb   = be_q;

    assign axi_bready  = (state == WRITE_RESP);

    assign axi_arvalid = (state == READ_ADDR);
    assign axi_araddr  = addr_q;

    assign axi_rready  = (state == READ_DATA);

    assign gnt_o       = (state == IDLE);
    assign rvalid_o    = (state == READ_DATA && axi_rvalid);
    assign rdata_o     = axi_rdata;

endmodule
