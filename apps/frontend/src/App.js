import React, { useState, useEffect } from 'react';
import { CloudIcon, ServerIcon, CogIcon, ChartBarIcon } from '@heroicons/react/24/outline';

function App() {
  const [services, setServices] = useState([]);
  const [metrics, setMetrics] = useState({});
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    // Simulate fetching service status
    const fetchServices = async () => {
      try {
        const response = await fetch('http://localhost:8000/api/services');
        const data = await response.json();
        setServices(data);
      } catch (error) {
        console.log('Using mock data for demo');
        setServices([
          { name: 'Frontend', status: 'healthy', version: '1.0.0', replicas: 3 },
          { name: 'API Gateway', status: 'healthy', version: '1.0.0', replicas: 2 },
          { name: 'User Service', status: 'healthy', version: '1.0.0', replicas: 2 },
          { name: 'Redis Cache', status: 'healthy', version: '6.2', replicas: 1 }
        ]);
      }
      setLoading(false);
    };

    fetchServices();
  }, []);

  const ServiceCard = ({ service }) => (
    <div className="bg-white rounded-lg shadow-md p-6 border-l-4 border-green-500">
      <div className="flex items-center justify-between">
        <div>
          <h3 className="text-lg font-semibold text-gray-900">{service.name}</h3>
          <p className="text-sm text-gray-600">Version {service.version}</p>
        </div>
        <div className="text-right">
          <span className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium ${
            service.status === 'healthy' ? 'bg-green-100 text-green-800' : 'bg-red-100 text-red-800'
          }`}>
            {service.status}
          </span>
          <p className="text-sm text-gray-600 mt-1">{service.replicas} replicas</p>
        </div>
      </div>
    </div>
  );

  const MetricCard = ({ title, value, icon: Icon, color }) => (
    <div className="bg-white rounded-lg shadow-md p-6">
      <div className="flex items-center">
        <div className={`p-3 rounded-full ${color}`}>
          <Icon className="h-6 w-6 text-white" />
        </div>
        <div className="ml-4">
          <p className="text-sm font-medium text-gray-600">{title}</p>
          <p className="text-2xl font-semibold text-gray-900">{value}</p>
        </div>
      </div>
    </div>
  );

  if (loading) {
    return (
      <div className="min-h-screen bg-gray-50 flex items-center justify-center">
        <div className="animate-spin rounded-full h-32 w-32 border-b-2 border-blue-600"></div>
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-gray-50">
      {/* Header */}
      <header className="bg-white shadow-sm border-b border-gray-200">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex justify-between items-center py-6">
            <div className="flex items-center">
              <CloudIcon className="h-8 w-8 text-blue-600 mr-3" />
              <h1 className="text-2xl font-bold text-gray-900">Cloud Deployment Dashboard</h1>
            </div>
            <div className="flex items-center space-x-4">
              <span className="text-sm text-gray-600">Multi-Cloud Infrastructure</span>
              <div className="w-3 h-3 bg-green-500 rounded-full animate-pulse"></div>
            </div>
          </div>
        </div>
      </header>

      {/* Main Content */}
      <main className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        {/* Metrics Overview */}
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6 mb-8">
          <MetricCard
            title="Active Services"
            value={services.length}
            icon={ServerIcon}
            color="bg-blue-500"
          />
          <MetricCard
            title="Total Replicas"
            value={services.reduce((sum, s) => sum + s.replicas, 0)}
            icon={CogIcon}
            color="bg-green-500"
          />
          <MetricCard
            title="Uptime"
            value="99.9%"
            icon={ChartBarIcon}
            color="bg-purple-500"
          />
          <MetricCard
            title="Regions"
            value="3"
            icon={CloudIcon}
            color="bg-orange-500"
          />
        </div>

        {/* Services Status */}
        <div className="bg-white rounded-lg shadow-md p-6 mb-8">
          <h2 className="text-lg font-semibold text-gray-900 mb-4">Service Status</h2>
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            {services.map((service, index) => (
              <ServiceCard key={index} service={service} />
            ))}
          </div>
        </div>

        {/* Deployment Info */}
        <div className="bg-white rounded-lg shadow-md p-6">
          <h2 className="text-lg font-semibold text-gray-900 mb-4">Deployment Information</h2>
          <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
            <div className="text-center">
              <h3 className="text-sm font-medium text-gray-600">Container Runtime</h3>
              <p className="text-lg font-semibold text-gray-900">Docker</p>
            </div>
            <div className="text-center">
              <h3 className="text-sm font-medium text-gray-600">Orchestration</h3>
              <p className="text-lg font-semibold text-gray-900">Kubernetes</p>
            </div>
            <div className="text-center">
              <h3 className="text-sm font-medium text-gray-600">Infrastructure</h3>
              <p className="text-lg font-semibold text-gray-900">Terraform</p>
            </div>
          </div>
        </div>
      </main>
    </div>
  );
}

export default App;
