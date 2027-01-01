FROM docker.io/python:3.14-trixie AS build

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y build-essential\
    pkg-config \
    gperf \
    tcl-dev \
    libreadline-dev \
    libffi-dev \
    cmake

RUN curl https://sh.rustup.rs -sSf | sh -s -- -y

ENV PATH="/root/.cargo/bin:${PATH}"
RUN cargo install quaigh

RUN apt-get install -y flex bison
RUN mkdir -p /iverilog
WORKDIR /iverilog_build
RUN curl -L https://github.com/steveicarus/iverilog/archive/refs/tags/v13_0.tar.gz | \
    tar -xzvC . --strip-components=1 && \
    sh autoconf.sh && \
    ./configure --prefix=/iverilog && \
    make -j$(nproc) && \
    make install

RUN mkdir -p /yosys
WORKDIR /yosys_build
RUN curl -L https://github.com/YosysHQ/yosys/releases/download/v0.72/yosys.tar.gz | tar -xzC . && \
    mkdir -p build && cd build && \
    cmake -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/yosys .. && \
    make -j$(nproc) && \
    make -j$(nproc) install

# ---
FROM docker.io/python:3.14-trixie

COPY --from=build /root/.cargo/bin/quaigh /usr/bin/quaigh
COPY --from=build /iverilog /iverilog
COPY --from=build /yosys /yosys

ARG FAULT_VERSION
RUN python3 -m ensurepip &&\
    python3 -m pip install --upgrade "fault-dft==$FAULT_VERSION" pytest
    
WORKDIR /src
RUN curl -L https://github.com/AUCOHL/Fault/archive/refs/tags/$FAULT_VERSION.tar.gz | \
    tar -xzvC . --strip-components 1

ENV FAULT_IVERILOG=/iverilog/bin/iverilog
ENV FAULT_IVL_BASE=/iverilog/lib/ivl
ENV PATH="/yosys/bin:/iverilog/bin:${PATH}"

# Sanity Checks; may OOM in CI
# RUN PYTEST_FAULT_BIN=fault pytest -v

WORKDIR /

CMD ["/bin/bash"]
