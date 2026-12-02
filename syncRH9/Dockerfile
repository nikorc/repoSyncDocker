ARG RHEL_VERSION=10
FROM registry.access.redhat.com/ubi${RHEL_VERSION}/ubi:latest
ARG RHEL_VERSION
ENV RHEL_VERSION=${RHEL_VERSION}
RUN dnf install --allowerasing -y dnf-plugins-core subscription-manager createrepo_c curl && dnf clean all
COPY reposync.sh /usr/local/bin/reposync.sh
RUN chmod 755 /usr/local/bin/reposync.sh
ENTRYPOINT ["/usr/local/bin/reposync.sh"]
