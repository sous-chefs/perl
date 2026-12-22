# frozen_string_literal: true

require 'spec_helper'

describe 'cpan_module' do
  step_into :cpan_module
  platform 'ubuntu', '24.04'

  let(:installed_version) { '' }

  before do
    shellout = instance_double(Mixlib::ShellOut, run_command: nil, stdout: installed_version.dup, error?: false)

    allow(Mixlib::ShellOut).to receive(:new).and_return(shellout)
  end

  context 'with install action' do
    recipe do
      cpan_module 'Test::MockModule'
    end

    it { is_expected.to install_cpan_module('Test::MockModule') }

    it do
      is_expected.to run_execute('CPAN :install Test::MockModule').with(
        cwd: '/root',
        command: '/usr/local/bin/cpanm --quiet --notest Test::MockModule',
        environment: { 'HOME' => '/root', 'PATH' => '/usr/local/bin:/usr/bin:/bin' }
      )
    end

    context 'when the module is already installed' do
      let(:installed_version) { '1.08' }

      it { is_expected.not_to run_execute('CPAN :install Test::MockModule') }
    end
  end

  context 'with custom properties' do
    recipe do
      cpan_module 'Test::MockModule' do
        cpanm_path '/opt/cpanm'
        cwd '/tmp'
        force true
        test true
        version '>= 1.01'
      end
    end

    it do
      is_expected.to run_execute('CPAN :install Test::MockModule').with(
        cwd: '/tmp',
        command: '/opt/cpanm --quiet --force Test::MockModule~">= 1.01"'
      )
    end

    context 'when the installed version satisfies the constraint' do
      let(:installed_version) { 'v1.01_02' }

      it { is_expected.not_to run_execute('CPAN :install Test::MockModule') }
    end
  end

  context 'with an installed module and a version requirement' do
    let(:installed_version) { '3.23.900' }

    {
      '==3.23.900' => true,
      '== 3.23.900' => true,
      '==3.23.899' => false,
      '3.23.899' => true,
      '3.23.901' => false,
      '>= 3.0, < 4.0' => true,
      '>= 3.0, < 3.1' => false,
    }.each do |requirement, satisfied|
      context "with version #{requirement}" do
        recipe do
          cpan_module 'Test::MockModule' do
            version requirement
          end
        end

        if satisfied
          it { is_expected.not_to run_execute('CPAN :install Test::MockModule') }
        else
          it { is_expected.to run_execute('CPAN :install Test::MockModule') }
        end
      end
    end
  end

  context 'with uninstall action' do
    recipe do
      cpan_module 'Test::MockModule' do
        action :uninstall
      end
    end

    it { is_expected.to uninstall_cpan_module('Test::MockModule') }

    it do
      is_expected.to run_execute('CPAN :uninstall Test::MockModule').with(
        cwd: '/root',
        command: '/usr/local/bin/cpanm --uninstall Test::MockModule'
      )
    end
  end
end
